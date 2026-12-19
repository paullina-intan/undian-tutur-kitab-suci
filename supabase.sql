-- =====================================================================
-- Skema Supabase untuk Undian Lomba Tutur Kitab Suci
-- Jalankan seluruh isi file ini di Supabase > SQL Editor > New query
-- =====================================================================

-- ---------- Tabel ----------
create table if not exists public.peserta (
  no          int primary key,
  nama        text not null,
  lingkungan  text
);

create table if not exists public.materi (
  no      int primary key,          -- NO. CERITA
  judul   text not null,
  perikop text,                     -- PERIKOP BACAAN
  kuota   int  not null default 1   -- JUMLAH PESERTA
);

create table if not exists public.undian (
  id          bigint generated always as identity primary key,
  peserta_no  int not null unique references public.peserta(no) on delete cascade,
  materi_no   int not null references public.materi(no) on delete cascade,
  waktu       timestamptz not null default now()
);

create table if not exists public.pengaturan (
  id     int primary key default 1 check (id = 1),
  dibuka boolean not null default false   -- undian ditutup sampai panitia membukanya
);
insert into public.pengaturan (id, dibuka) values (1, false)
on conflict (id) do nothing;

-- ---------- View status peserta (tanpa menampilkan hasil undian) ----------
create or replace view public.peserta_status as
select p.no, p.nama, p.lingkungan,
       exists (select 1 from public.undian u where u.peserta_no = p.no) as sudah
from public.peserta p;

-- ---------- Row Level Security ----------
alter table public.peserta    enable row level security;
alter table public.materi     enable row level security;
alter table public.undian     enable row level security;
alter table public.pengaturan enable row level security;

-- Pengunjung (anon) hanya boleh membaca pengaturan; data lain lewat view/fungsi.
drop policy if exists anon_read_pengaturan on public.pengaturan;
create policy anon_read_pengaturan on public.pengaturan
  for select to anon, authenticated using (true);

-- Panitia (login Supabase Auth) boleh melakukan apa saja.
drop policy if exists admin_all_peserta on public.peserta;
create policy admin_all_peserta on public.peserta
  for all to authenticated using (true) with check (true);

drop policy if exists admin_all_materi on public.materi;
create policy admin_all_materi on public.materi
  for all to authenticated using (true) with check (true);

drop policy if exists admin_all_undian on public.undian;
create policy admin_all_undian on public.undian
  for all to authenticated using (true) with check (true);

drop policy if exists admin_all_pengaturan on public.pengaturan;
create policy admin_all_pengaturan on public.pengaturan
  for all to authenticated using (true) with check (true);

grant select on public.peserta_status to anon, authenticated;
grant select on public.pengaturan     to anon, authenticated;

-- ---------- Fungsi undi (atomik, menghormati kuota) ----------
-- Dipanggil peserta dari HP. Satu peserta hanya bisa mendapat satu cerita.
-- Setiap "slot" kuota yang tersisa punya peluang yang sama untuk terpilih.
create or replace function public.draw_story(p_peserta_no int)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  v_dibuka  boolean;
  v_materi  int;
  v_hasil   json;
begin
  if not exists (select 1 from peserta where no = p_peserta_no) then
    raise exception 'PESERTA_TIDAK_ADA';
  end if;

  -- Kunci agar dua peserta yang menekan tombol bersamaan tidak berebut slot yang sama.
  perform pg_advisory_xact_lock(7001);

  select materi_no into v_materi from undian where peserta_no = p_peserta_no;

  -- Peserta yang sudah mengundi tetap bisa melihat hasilnya walau undian ditutup.
  if v_materi is null then
    select dibuka into v_dibuka from pengaturan where id = 1;
    if not coalesce(v_dibuka, false) then
      raise exception 'UNDIAN_DITUTUP';
    end if;

    select m.no into v_materi
    from materi m
    cross join lateral generate_series(
      1, greatest(m.kuota - (select count(*) from undian u where u.materi_no = m.no), 0)::int
    ) as slot
    order by random()
    limit 1;

    if v_materi is null then
      raise exception 'KUOTA_HABIS';
    end if;

    insert into undian (peserta_no, materi_no) values (p_peserta_no, v_materi);
  end if;

  select json_build_object(
           'peserta_no', p_peserta_no,
           'nama',       (select nama from peserta where no = p_peserta_no),
           'materi_no',  m.no,
           'judul',      m.judul,
           'perikop',    m.perikop
         )
  into v_hasil
  from materi m where m.no = v_materi;

  return v_hasil;
end;
$$;

revoke all on function public.draw_story(int) from public;
grant execute on function public.draw_story(int) to anon, authenticated;
