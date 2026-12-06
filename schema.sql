-- =====================================================================
-- TIPO: skema database (PostgreSQL / Supabase)
-- Jalankan seluruh file ini SEKALI di Supabase > SQL Editor.
-- Aman diulang: semua tabel memakai "if not exists", fungsi memakai "create or replace".
-- Semua akses data lewat fungsi tipo_* di bawah. Tabel tidak bisa dibaca langsung dari aplikasi (RLS aktif tanpa kebijakan).
-- =====================================================================

-- Jika muncul "permission denied for schema public": di SQL Editor, ubah pilihan Role (di sebelah tombol Run) menjadi "postgres", lalu Run lagi.
do $$ begin
  begin execute 'grant usage, create on schema public to postgres'; exception when others then null; end;
end $$;

create table if not exists stores (
  id uuid primary key default gen_random_uuid(),
  nama text not null,
  tagline text not null default '',
  alamat text not null default '',
  telepon text not null default '',
  bank text not null default '',
  norek text not null default '',
  atasnama text not null default '',
  qris text not null default '',
  tz text not null default 'Asia/Jakarta',
  tagih_hari int not null default 7,
  ingat_hari int not null default 3,
  dibuat timestamptz not null default now()
);

create table if not exists members (
  store_id uuid not null references stores(id) on delete cascade,
  user_id uuid not null,
  role text not null check (role in ('owner','staff')),
  nama text not null,
  email text not null default '',
  aktif boolean not null default true,
  dibuat timestamptz not null default now(),
  primary key (store_id, user_id)
);
create index if not exists members_user on members(user_id);

create table if not exists invites (
  code text primary key,
  store_id uuid not null references stores(id) on delete cascade,
  role text not null check (role in ('owner','staff')),
  nama text not null default '',
  dibuat_oleh uuid,
  kedaluwarsa timestamptz not null default now() + interval '7 days',
  dipakai_oleh uuid,
  dipakai_pada timestamptz
);

create table if not exists barang (
  store_id uuid not null references stores(id) on delete cascade,
  kode text not null,
  nama text not null,
  kat text not null default '',
  satuan text not null default 'pcs',
  hb numeric not null default 0,
  he numeric not null default 0,
  hg numeric not null default 0,
  min numeric not null default 0,
  sup text not null default '',
  awal numeric not null default 0,
  primary key (store_id, kode)
);

create table if not exists barcode (
  store_id uuid not null references stores(id) on delete cascade,
  barcode text not null,
  kode text not null,
  primary key (store_id, barcode)
);

create table if not exists masuk (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  tgl date not null, kode text not null, jumlah numeric not null, harga numeric not null default 0,
  sup text not null default '', ref text not null default '', petugas text not null default '',
  client_id text, dibuat timestamptz not null default now()
);
create index if not exists masuk_s on masuk(store_id, tgl);
create unique index if not exists masuk_cid on masuk(store_id, client_id) where client_id is not null;

create table if not exists keluar (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  tgl date not null, kode text not null, jumlah numeric not null, jenis text not null default 'Eceran', harga numeric not null default 0,
  petugas text not null default '', ref text not null default '',
  client_id text, dibuat timestamptz not null default now()
);
create index if not exists keluar_s on keluar(store_id, tgl);
create index if not exists keluar_ref on keluar(store_id, ref);
create unique index if not exists keluar_cid on keluar(store_id, client_id) where client_id is not null;

create table if not exists opname (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  tgl date not null, kode text not null, sistem numeric not null default 0, fisik numeric not null,
  alasan text not null default '', petugas text not null default '',
  client_id text, dibuat timestamptz not null default now()
);
create index if not exists opname_s on opname(store_id, tgl);
create unique index if not exists opname_cid on opname(store_id, client_id) where client_id is not null;

create table if not exists pelanggan (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  nama text not null, tel text not null default '', alamat text not null default '', kredit boolean not null default false,
  tempo int not null default 0, plafon numeric not null default 0, aktif boolean not null default true
);
create unique index if not exists pelanggan_nama on pelanggan(store_id, lower(nama));

create table if not exists supplier (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  nama text not null, tel text not null default '', alamat text not null default '', tempo int not null default 0, aktif boolean not null default true
);
create unique index if not exists supplier_nama on supplier(store_id, lower(nama));

create table if not exists penjualan (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  no text not null, tgl date not null, pelanggan text not null default '', alamat text not null default '', metode text not null,
  total numeric not null, dp numeric not null default 0, tempo date, petugas text not null default '',
  status text not null default 'Aktif', client_id text, dibuat timestamptz not null default now(),
  unique (store_id, no)
);
create unique index if not exists penjualan_cid on penjualan(store_id, client_id) where client_id is not null;

create table if not exists bayar (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  tgl date not null, no text not null, jumlah numeric not null, metode text not null default 'Tunai',
  petugas text not null default '', catatan text not null default '', client_id text
);
create index if not exists bayar_no on bayar(store_id, no);
create unique index if not exists bayar_cid on bayar(store_id, client_id) where client_id is not null;

create table if not exists pembelian (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  no text not null, tgl date not null, supplier text not null default '', metode text not null,
  total numeric not null, dp numeric not null default 0, tempo date, petugas text not null default '',
  status text not null default 'Aktif', notasup text not null default '', client_id text, dibuat timestamptz not null default now(),
  unique (store_id, no)
);
create unique index if not exists pembelian_cid on pembelian(store_id, client_id) where client_id is not null;

create table if not exists bayarh (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  tgl date not null, no text not null, jumlah numeric not null, metode text not null default 'Tunai',
  petugas text not null default '', catatan text not null default '', client_id text
);
create index if not exists bayarh_no on bayarh(store_id, no);
create unique index if not exists bayarh_cid on bayarh(store_id, client_id) where client_id is not null;

create table if not exists biaya (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  tgl date not null, kategori text not null, ket text not null default '', jumlah numeric not null,
  metode text not null default 'Tunai', petugas text not null default '', client_id text
);
create index if not exists biaya_s on biaya(store_id, tgl);
create unique index if not exists biaya_cid on biaya(store_id, client_id) where client_id is not null;

create table if not exists retur (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  tgl date not null, no text not null, jenis text not null, ref text not null, nilai numeric not null,
  cara text not null, tunai numeric not null default 0, petugas text not null default '', barang text not null default '',
  client_id text
);
create index if not exists retur_ref on retur(store_id, ref);
create unique index if not exists retur_cid on retur(store_id, client_id) where client_id is not null;

-- Keamanan: semua tabel dikunci. Aplikasi hanya boleh memanggil fungsi tipo_*.
alter table stores enable row level security;   alter table members enable row level security;
alter table invites enable row level security;  alter table barang enable row level security;
alter table barcode enable row level security;  alter table masuk enable row level security;
alter table keluar enable row level security;   alter table opname enable row level security;
alter table pelanggan enable row level security; alter table supplier enable row level security;
alter table penjualan enable row level security; alter table bayar enable row level security;
alter table pembelian enable row level security; alter table bayarh enable row level security;
alter table biaya enable row level security;    alter table retur enable row level security;


-- Pembaruan untuk database yang sudah dibuat dari versi sebelumnya (aman dijalankan berulang)
alter table pelanggan add column if not exists alamat text not null default '';
alter table supplier add column if not exists alamat text not null default '';
alter table penjualan add column if not exists alamat text not null default '';
alter table stores add column if not exists qris text not null default '';
alter table members add column if not exists izin jsonb not null default '{}';
alter table penjualan add column if not exists ongkir numeric not null default 0;
alter table penjualan add column if not exists antar text not null default '';

-- undangan lewat email (tanpa kode): staf cukup daftar/masuk dengan email ini, lalu otomatis menjadi anggota
create table if not exists invite_email (
  store_id uuid not null references stores(id) on delete cascade,
  email text not null,
  role text not null default 'staff' check (role in ('owner','staff')),
  nama text not null default '',
  dibuat_oleh uuid,
  dibuat timestamptz not null default now(),
  primary key (store_id, email)
);
create index if not exists invite_email_em on invite_email(email);

-- =====================================================================
-- FUNGSI BANTU (internal, tidak bisa dipanggil dari aplikasi)
-- =====================================================================
create or replace function t_tgl(s text) returns date language plpgsql immutable as $$
begin
  if s is null or s !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'Tanggal tidak valid'; end if;
  return s::date;
exception when others then raise exception 'Tanggal tidak valid';
end $$;

create or replace function t_ymd(d date) returns text language sql immutable as $$ select coalesce(to_char(d,'YYYY-MM-DD'),'') $$;

create or replace function t_hari(sid uuid) returns date language sql stable as $$
  select (now() at time zone (select tz from stores where id = sid))::date $$;


-- v30 tahap 1: diskon, PPN, satuan besar
alter table stores add column if not exists ppn numeric not null default 0;
alter table barang add column if not exists sat2 text not null default '';
alter table barang add column if not exists isi2 numeric not null default 1;
alter table barang add column if not exists he2 numeric not null default 0;
alter table barang add column if not exists hg2 numeric not null default 0;
alter table keluar add column if not exists sat text not null default '';
alter table keluar add column if not exists isi numeric not null default 1;
alter table keluar add column if not exists diskon numeric not null default 0;
alter table penjualan add column if not exists diskon numeric not null default 0;
alter table penjualan add column if not exists ppn numeric not null default 0;
alter table penjualan add column if not exists ppn_persen numeric not null default 0;

create or replace function t_barang(sid uuid, kd text) returns barang language plpgsql stable as $$
declare b barang;
begin
  select * into b from barang where store_id = sid and upper(trim(kode)) = upper(trim(coalesce(kd,'')));
  if not found then raise exception 'Kode barang tidak dikenal: %', coalesce(kd,''); end if;
  return b;
end $$;

-- Memutar ulang seluruh pergerakan barang: stok, harga pokok rata-rata bergerak, dan angka laporan untuk rentang [dari, sampai].
-- dari = null berarti hanya menghitung stok.
create or replace function t_replay(sid uuid, dari date, sampai date) returns jsonb language plpgsql stable as $$
declare
  st jsonb := '{}'; nm jsonb := '{}'; item jsonb := '{}'; harian jsonb := '{}';
  e record; r record; s jsonb; it jsonb; hr jsonb;
  q numeric; av numeric; p0 numeric; base numeric; cogs numeric; rev numeric; diff numeric;
  omzet numeric := 0; hpp numeric := 0; opnv numeric := 0; kasm numeric := 0; kask numeric := 0; inr boolean;
begin
  for r in select upper(trim(kode)) k, nama, awal, hb from barang where store_id = sid loop
    st := st || jsonb_build_object(r.k, jsonb_build_object('q', r.awal, 'avg', r.hb, 'la', null));
    nm := nm || jsonb_build_object(r.k, r.nama);
  end loop;
  for e in
    select tgl t, 0 o, id, upper(trim(kode)) k, jumlah q, harga h, (ref !~ '^(BL-|R:)') man, 0::numeric f from masuk where store_id = sid
    union all select tgl, 1, id, upper(trim(kode)), jumlah, harga, (ref = ''), 0 from keluar where store_id = sid
    union all select tgl, 2, id, upper(trim(kode)), 0, 0, false, fisik from opname where store_id = sid
    order by 1, 2, 3
  loop
    s := coalesce(st -> e.k, jsonb_build_object('q', 0, 'avg', 0, 'la', null));
    q := (s->>'q')::numeric; av := (s->>'avg')::numeric;
    inr := dari is not null and e.t >= dari and e.t <= sampai;
    if e.o = 0 and e.q < 0 then
      q := q + e.q;                                  -- retur ke supplier: harga rata-rata tetap
    elsif e.o = 0 then
      p0 := case when e.h > 0 then e.h else av end; base := greatest(q, 0);
      av := case when base + e.q > 0 then (base * av + e.q * p0) / (base + e.q) else p0 end;
      q := q + e.q;
      if inr and e.man then kask := kask + e.q * p0; end if;
      s := s || jsonb_build_object('la', t_ymd(e.t));
    elsif e.o = 1 then
      cogs := e.q * av; rev := e.q * e.h; q := q - e.q;
      if e.q > 0 then s := s || jsonb_build_object('la', t_ymd(e.t)); end if;
      if inr then
        omzet := omzet + rev; hpp := hpp + cogs;
        it := coalesce(item -> e.k, jsonb_build_object('kode', e.k, 'nama', coalesce(nm ->> e.k, e.k), 'qty', 0, 'omzet', 0, 'laba', 0));
        it := jsonb_build_object('kode', e.k, 'nama', it->>'nama', 'qty', (it->>'qty')::numeric + e.q, 'omzet', (it->>'omzet')::numeric + rev, 'laba', (it->>'laba')::numeric + rev - cogs);
        item := item || jsonb_build_object(e.k, it);
        hr := coalesce(harian -> t_ymd(e.t), jsonb_build_object('omzet', 0, 'laba', 0));
        hr := jsonb_build_object('omzet', (hr->>'omzet')::numeric + rev, 'laba', (hr->>'laba')::numeric + rev - cogs);
        harian := harian || jsonb_build_object(t_ymd(e.t), hr);
        if e.man then kasm := kasm + rev; end if;
      end if;
    else
      diff := e.f - q; q := e.f;
      if inr then opnv := opnv + diff * av; end if;
    end if;
    st := st || jsonb_build_object(e.k, s || jsonb_build_object('q', q, 'avg', av));
  end loop;
  return jsonb_build_object('st', st, 'omzet', omzet, 'hpp', hpp, 'opnv', opnv, 'kasm', kasm, 'kask', kask, 'item', item, 'harian', harian);
end $$;

-- Semua nota penjualan beserta sisa piutang
create or replace function t_json_nota(sid uuid) returns jsonb language sql stable as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'row', p.id, 'no', p.no, 'tgl', t_ymd(p.tgl), 'jam', to_char(p.dibuat at time zone 'Asia/Jakarta', 'HH24:MI'),  'pelanggan', p.pelanggan, 'alamat', p.alamat, 'metode', p.metode, 'total', p.total, 'dp', p.dp, 'ongkir', p.ongkir, 'antar', p.antar,
    'cicil', c.cicil, 'sisa', case when p.status = 'Batal' then 0 else greatest(0, p.total - p.dp - c.cicil) end,
    'tempo', t_ymd(p.tempo), 'petugas', p.petugas, 'batal', p.status = 'Batal') order by p.id), '[]'::jsonb)
  from penjualan p
  left join lateral (select coalesce(sum(b.jumlah), 0) cicil from bayar b where b.store_id = p.store_id and b.no = p.no) c on true
  where p.store_id = sid $$;

create or replace function t_json_beli(sid uuid) returns jsonb language sql stable as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'row', p.id, 'no', p.no, 'tgl', t_ymd(p.tgl), 'jam', to_char(p.dibuat at time zone 'Asia/Jakarta', 'HH24:MI'),  'supplier', p.supplier, 'metode', p.metode, 'total', p.total, 'dp', p.dp,
    'cicil', c.cicil, 'sisa', case when p.status = 'Batal' then 0 else greatest(0, p.total - p.dp - c.cicil) end,
    'tempo', t_ymd(p.tempo), 'petugas', p.petugas, 'batal', p.status = 'Batal', 'notaSup', p.notasup) order by p.id), '[]'::jsonb)
  from pembelian p
  left join lateral (select coalesce(sum(b.jumlah), 0) cicil from bayarh b where b.store_id = p.store_id and b.no = p.no) c on true
  where p.store_id = sid $$;

create or replace function t_slice_desc(a jsonb, n int) returns jsonb language sql immutable as $$
  select coalesce(jsonb_agg(x.v order by x.ord desc), '[]'::jsonb)
  from (select v, ord from jsonb_array_elements(a) with ordinality t(v, ord) order by ord desc limit n) x $$;

create or replace function t_toko_json(sid uuid) returns jsonb language sql stable as $$
  select jsonb_build_object('nama', nama, 'tagline', tagline, 'alamat', alamat, 'telepon', telepon, 'bank', bank, 'norek', norek, 'atasnama', atasnama, 'qris', qris, 'ppn', ppn)
  from stores where id = sid $$;

create or replace function t_num(s text) returns numeric language plpgsql immutable as $$
begin
  if s is null or btrim(s) = '' then return null; end if;
  return s::numeric;
exception when others then return null;
end $$;

create or replace function t_find(a jsonb, no text) returns jsonb language sql immutable as $$
  select e from jsonb_array_elements(a) e where e->>'no' = no limit 1 $$;

-- Izin anggota: diisi tipo_api per permintaan (pemilik otomatis semua izin)
create or replace function t_iz(k text) returns boolean language sql stable as $$
  select coalesce((nullif(current_setting('tipo.izin', true), '')::jsonb ->> k)::boolean, false) $$;

-- =====================================================================
-- DATA UNTUK LAYAR UTAMA (setara getData di versi Google Sheets)
-- =====================================================================
create or replace function t_getdata(sid uuid, pt text, own boolean) returns jsonb language plpgsql stable as $$
declare
  rp jsonb := t_replay(sid, null, null); st jsonb := rp -> 'st'; hari date := t_hari(sid); sx stores;
  b record; s jsonb; q numeric; av numeric; stt text; dead boolean;
  stok jsonb := '{}'; nrestok int := 0; ndead int := 0; nminus int := 0; nilai numeric := 0;
  barang_j jsonb; r_masuk jsonb; r_keluar jsonb; r_opname jsonb; hm numeric; hk numeric;
  nota_all jsonb := t_json_nota(sid); beli_all jsonb := t_json_beli(sid);
  keu jsonb; bel jsonb; lap jsonb; v_pel jsonb; v_sup jsonb; v_bc jsonb; sm jsonb; sk jsonb; kd text;
begin
  select * into sx from stores where id = sid;
  select coalesce(jsonb_object_agg(x.k, jsonb_build_array(x.a, x.b)), '{}') into sm from (select upper(trim(kode)) k, sum(jumlah) a, coalesce(sum(jumlah) filter (where tgl >= hari - 30), 0) b from masuk where store_id = sid group by 1) x;
  select coalesce(jsonb_object_agg(x.k, jsonb_build_array(x.a, x.b)), '{}') into sk from (select upper(trim(kode)) k, sum(jumlah) a, coalesce(sum(jumlah) filter (where tgl >= hari - 30), 0) b from keluar where store_id = sid group by 1) x;
  for b in select * from barang where store_id = sid order by kode loop
    s := coalesce(st -> upper(trim(b.kode)), '{}'::jsonb);
    q := coalesce((s->>'q')::numeric, 0); av := coalesce((s->>'avg')::numeric, 0);
    stt := case when q <= 0 then 'HABIS' when q <= b.min then 'RESTOK' else 'AMAN' end;
    dead := q > 0 and ((s->>'la') is null or (s->>'la')::date < hari - 60);
    if stt <> 'AMAN' then nrestok := nrestok + 1; end if;
    if dead then ndead := ndead + 1; end if;
    if q < 0 then nminus := nminus + 1; end if;
    nilai := nilai + greatest(q, 0) * av;
    kd := upper(trim(b.kode));
    stok := stok || jsonb_build_object(b.kode, jsonb_build_object('akhir', q, 'status', stt, 'nilai', greatest(q, 0) * av, 'dead', dead,
      'mAll', coalesce((sm->kd->>0)::numeric, 0), 'm30', coalesce((sm->kd->>1)::numeric, 0), 'kAll', coalesce((sk->kd->>0)::numeric, 0), 'k30', coalesce((sk->kd->>1)::numeric, 0)));
  end loop;
  select coalesce(jsonb_agg(jsonb_build_object('kode', kode, 'nama', nama, 'kat', kat, 'satuan', satuan, 'hb', hb, 'he', he, 'hg', hg, 'min', min, 'sup', sup, 'awal', awal, 'sat2', sat2, 'isi2', isi2, 'he2', he2, 'hg2', hg2) order by kode), '[]')
    into barang_j from barang where store_id = sid;
  select coalesce(sum(jumlah * harga), 0) into hm from masuk where store_id = sid and tgl = hari;
  select coalesce(sum(jumlah * harga), 0) into hk from keluar where store_id = sid and tgl = hari;

  select coalesce(jsonb_agg(x.j order by x.id desc), '[]') into r_masuk from (
    select m.id, jsonb_build_object('row', m.id, 'r', jsonb_build_array(t_ymd(m.tgl), m.kode, coalesce(b2.nama, m.kode), m.jumlah, coalesce(b2.satuan, ''), m.harga, m.jumlah * m.harga, m.sup, m.ref, m.petugas)) j
    from masuk m left join barang b2 on b2.store_id = m.store_id and upper(trim(b2.kode)) = upper(trim(m.kode))
    where m.store_id = sid order by m.id desc limit 25) x;
  select coalesce(jsonb_agg(x.j order by x.id desc), '[]') into r_keluar from (
    select m.id, jsonb_build_object('row', m.id, 'r', jsonb_build_array(t_ymd(m.tgl), m.kode, coalesce(b2.nama, m.kode), m.jumlah, coalesce(b2.satuan, ''), m.jenis, m.harga, m.jumlah * m.harga, m.petugas,
      case when coalesce((st -> upper(trim(m.kode)) ->> 'q')::numeric, 0) < 0 then 'STOK MINUS' else '' end)) j
    from keluar m left join barang b2 on b2.store_id = m.store_id and upper(trim(b2.kode)) = upper(trim(m.kode))
    where m.store_id = sid order by m.id desc limit 25) x;
  select coalesce(jsonb_agg(x.j order by x.id desc), '[]') into r_opname from (
    select m.id, jsonb_build_object('row', m.id, 'r', jsonb_build_array(t_ymd(m.tgl), m.kode, coalesce(b2.nama, m.kode), m.sistem, m.fisik, m.fisik - m.sistem, m.alasan, m.petugas)) j
    from opname m left join barang b2 on b2.store_id = m.store_id and upper(trim(b2.kode)) = upper(trim(m.kode))
    where m.store_id = sid order by m.id desc limit 25) x;

  select coalesce(jsonb_agg(jsonb_build_object('nama', p.nama, 'tel', p.tel, 'alamat', p.alamat, 'plafon', p.plafon, 'tempo', p.tempo, 'nota', s.n, 'total', s.tot, 'piutang', s.pi, 'terakhir', coalesce(s.last, '')) order by s.last desc nulls last, p.id), '[]') into v_pel
    from pelanggan p left join lateral (select count(*) filter (where not (e->>'batal')::boolean) n, coalesce(sum((e->>'total')::numeric) filter (where not (e->>'batal')::boolean), 0) tot,
      coalesce(sum((e->>'sisa')::numeric), 0) pi, max(e->>'tgl') filter (where not (e->>'batal')::boolean) last from jsonb_array_elements(nota_all) e where lower(e->>'pelanggan') = lower(p.nama)) s on true where p.store_id = sid;
  select coalesce(jsonb_agg(jsonb_build_object('nama', p.nama, 'tel', p.tel, 'alamat', p.alamat, 'nota', s.n, 'total', s.tot, 'hutang', s.pi, 'terakhir', coalesce(s.last, '')) order by s.last desc nulls last, p.id), '[]') into v_sup
    from supplier p left join lateral (select count(*) filter (where not (e->>'batal')::boolean) n, coalesce(sum((e->>'total')::numeric) filter (where not (e->>'batal')::boolean), 0) tot,
      coalesce(sum((e->>'sisa')::numeric), 0) pi, max(e->>'tgl') filter (where not (e->>'batal')::boolean) last from jsonb_array_elements(beli_all) e where lower(e->>'supplier') = lower(p.nama)) s on true where p.store_id = sid;
  select coalesce(jsonb_object_agg(barcode, kode), '{}') into v_bc from barcode where store_id = sid;

  keu := jsonb_build_object('siap', true, 'owner', own, 'tagih', sx.tagih_hari, 'pelanggan', v_pel,
    'piutang', (select coalesce(jsonb_agg(e order by coalesce(nullif(e->>'tempo', ''), e->>'tgl'), (e->>'row')::bigint), '[]') from jsonb_array_elements(nota_all) e where (e->>'sisa')::numeric > 0.5),
    'nota', t_slice_desc(nota_all, 30),
    'jualHari', (select coalesce(sum((e->>'total')::numeric), 0) from jsonb_array_elements(nota_all) e where not (e->>'batal')::boolean and e->>'tgl' = t_ymd(hari)));
  bel := jsonb_build_object('siap', true, 'owner', own, 'supplier', v_sup, 'nota', t_slice_desc(beli_all, 30),
    'beliHari', (select coalesce(sum((e->>'total')::numeric), 0) from jsonb_array_elements(beli_all) e where not (e->>'batal')::boolean and e->>'tgl' = t_ymd(hari)));
  if own then
    bel := bel || jsonb_build_object('ingat', sx.ingat_hari,
      'hutang', (select coalesce(jsonb_agg(e order by coalesce(nullif(e->>'tempo', ''), e->>'tgl'), (e->>'row')::bigint), '[]') from jsonb_array_elements(beli_all) e where (e->>'sisa')::numeric > 0.5));
    lap := jsonb_build_object('siap', true, 'owner', true,
      'biaya', (select coalesce(jsonb_agg(jsonb_build_object('row', x.id, 'tgl', t_ymd(x.tgl), 'kat', x.kategori, 'ket', x.ket, 'jumlah', x.jumlah, 'metode', x.metode) order by x.id desc), '[]')
                from (select * from biaya where store_id = sid order by id desc limit 25) x),
      'bulanIni', (select coalesce(sum(jumlah), 0) from biaya where store_id = sid and to_char(tgl, 'YYYY-MM') = to_char(hari, 'YYYY-MM')));
  elsif t_iz('biaya') or t_iz('laporan') then
    lap := jsonb_build_object('siap', true, 'owner', true,
      'biaya', (select coalesce(jsonb_agg(jsonb_build_object('row', x.id, 'tgl', t_ymd(x.tgl), 'kat', x.kategori, 'ket', x.ket, 'jumlah', x.jumlah, 'metode', x.metode) order by x.id desc), '[]')
                from (select * from biaya where store_id = sid order by id desc limit 25) x),
      'bulanIni', (select coalesce(sum(jumlah), 0) from biaya where store_id = sid and to_char(tgl, 'YYYY-MM') = to_char(hari, 'YYYY-MM')));
  else
    lap := jsonb_build_object('siap', true, 'owner', false);
  end if;

  return jsonb_build_object('hariIni', t_ymd(hari), 'petugas', pt, 'owner', own, 'barang', barang_j, 'stok', stok,
    'ringkasan', jsonb_build_object('masuk', hm, 'keluar', hk, 'nilai', nilai, 'restok', nrestok, 'dead', ndead, 'minus', nminus),
    'riwayat', jsonb_build_object('masuk', r_masuk, 'keluar', r_keluar, 'opname', r_opname),
    'keu', keu, 'bel', bel, 'lap', lap, 'toko', t_toko_json(sid), 'bc', v_bc, 'izin', coalesce(nullif(current_setting('tipo.izin', true), '')::jsonb, '{}'::jsonb));
end $$;

-- =====================================================================
-- TRANSAKSI
-- =====================================================================
create or replace function t_nomor(sid uuid, tbl text, awalan text, tg date) returns text language plpgsql as $$
declare pre text := awalan || to_char(tg, 'YYMMDD') || '-'; n int;
begin
  execute format('select coalesce(max(substr(no, %s)::int), 0) + 1 from %I where store_id = $1 and no ~ $2', length(pre) + 1, tbl)
    into n using sid, '^' || pre || '[0-9]+$';
  return pre || lpad(n::text, 3, '0');
end $$;

create or replace function t_cid(cid text, i int) returns text language sql immutable as $$ select case when cid is null then null else cid || '#' || i end $$;

-- ---- barang masuk / keluar / opname (satuan) ----
create or replace function t_masuk(sid uuid, o jsonb, pt text, cid text) returns void language plpgsql as $$
declare b barang := t_barang(sid, o->>'kode'); jml numeric := coalesce(t_num(o->>'jumlah'), 0);
begin
  if not (jml > 0) then raise exception 'Jumlah harus lebih dari 0'; end if;
  insert into masuk(store_id, tgl, kode, jumlah, harga, sup, ref, petugas, client_id)
  values (sid, t_tgl(o->>'tgl'), b.kode, jml, greatest(coalesce(t_num(o->>'harga'), 0), 0), left(coalesce(o->>'sup', ''), 80), left(coalesce(o->>'nota', ''), 40), pt, cid);
end $$;

create or replace function t_keluar(sid uuid, o jsonb, pt text, cid text) returns void language plpgsql as $$
declare b barang := t_barang(sid, o->>'kode'); jml numeric := coalesce(t_num(o->>'jumlah'), 0); jns text; h numeric;
begin
  if not (jml > 0) then raise exception 'Jumlah harus lebih dari 0'; end if;
  jns := case when o->>'jenis' = 'Grosir' then 'Grosir' else 'Eceran' end;
  h := coalesce(t_num(o->>'harga'), 0);
  if h <= 0 then h := case when jns = 'Grosir' then b.hg else b.he end; end if;
  insert into keluar(store_id, tgl, kode, jumlah, jenis, harga, petugas, ref, client_id)
  values (sid, t_tgl(o->>'tgl'), b.kode, jml, jns, h, pt, '', cid);
end $$;

create or replace function t_opname(sid uuid, o jsonb, pt text, cid text) returns void language plpgsql as $$
declare b barang := t_barang(sid, o->>'kode'); f numeric := t_num(o->>'fisik'); sis numeric;
begin
  if f is null or f < 0 then raise exception 'Stok fisik tidak valid'; end if;
  sis := coalesce((t_replay(sid, null, null) -> 'st' -> upper(trim(b.kode)) ->> 'q')::numeric, 0);
  insert into opname(store_id, tgl, kode, sistem, fisik, alasan, petugas, client_id)
  values (sid, t_tgl(o->>'tgl'), b.kode, sis, f, left(coalesce(nullif(o->>'alasan', ''), 'Lainnya'), 60), pt, cid);
end $$;

-- ---- penjualan ----
create or replace function t_jual(sid uuid, o jsonb, pt text, cid text) returns text language plpgsql as $$
declare
  tg date := t_tgl(o->>'tgl'); items jsonb := coalesce(o->'items', '[]'); n int := jsonb_array_length(coalesce(o->'items', '[]'));
  metode text; cust pelanggan; pnm text; total numeric := 0; dp numeric; sisa numeric; tmp date; nomor text;
  i int; it jsonb; b barang; jml numeric; hrg numeric; jns text; lines jsonb := '[]'; l jsonb; alm text; tl text; ongk numeric; antr text; hexp numeric;
  usat text; isi numeric; gross numeric; dsc numeric; sumnet numeric := 0; nd numeric := 0; npc numeric; alloc numeric; rest numeric; fin numeric; sumfin numeric := 0;
  piu numeric; totdis numeric := 0; ppnp numeric := 0; ppnv numeric := 0; bq numeric; hchg boolean := false;
begin
  if n = 0 then raise exception 'Nota kosong: tambahkan barang dulu'; end if;
  if n > 40 then raise exception 'Maksimal 40 barang per nota'; end if;
  metode := case o->>'metode' when 'Tunai' then 'Tunai' when 'Transfer' then 'Transfer' when 'QRIS' then 'QRIS' when 'Kredit' then 'Kredit' else null end;
  if metode is null then raise exception 'Metode bayar tidak valid'; end if;
  select * into cust from pelanggan where store_id = sid and lower(pelanggan.nama) = lower(btrim(coalesce(o->>'pelanggan', '')));
  pnm := case when cust.id is not null then cust.nama else btrim(coalesce(o->>'pelanggan', '')) end;
  if metode = 'Kredit' and pnm = '' then raise exception 'Isi nama pelanggan untuk nota kredit'; end if;
  alm := left(btrim(coalesce(o->>'alamat', '')), 160); if alm = '' then alm := coalesce(cust.alamat, ''); end if;
  tl := left(btrim(coalesce(o->>'tel', '')), 40);
  for i in 0 .. n - 1 loop
    it := items -> i; b := t_barang(sid, it->>'kode');
    jml := coalesce(t_num(it->>'jumlah'), 0);
    if not (jml > 0) then raise exception 'Jumlah % harus lebih dari 0', b.kode; end if;
    jns := case when it->>'jenis' = 'Grosir' then 'Grosir' else 'Eceran' end;
    usat := btrim(coalesce(it->>'sat', '')); isi := 1;
    if usat <> '' and b.sat2 <> '' and lower(usat) = lower(b.sat2) and b.isi2 > 1 then isi := b.isi2; usat := b.sat2; else usat := ''; end if;
    hrg := coalesce(t_num(it->>'harga'), 0);
    if hrg < 0 then raise exception 'Harga % tidak valid', b.kode; end if;
    if isi > 1 then
      hexp := case when jns = 'Grosir' and b.hg2 > 0 then b.hg2 when b.he2 > 0 then b.he2 when jns = 'Grosir' and b.hg > 0 then b.hg * isi else b.he * isi end;
    else
      hexp := case when jns = 'Grosir' and b.hg > 0 then b.hg else b.he end;
    end if;
    if hrg = 0 then hrg := hexp; end if;
    if not t_iz('harga') and hrg <> hexp then raise exception 'Anda tidak punya izin mengubah harga (%). Minta pemilik.', b.nama; end if;
    if hrg <> hexp then hchg := true; end if;
    gross := round(jml * hrg);
    dsc := least(greatest(coalesce(round(t_num(it->>'diskon')), 0), 0), gross);
    if dsc > 0 and not t_iz('harga') then raise exception 'Anda tidak punya izin memberi diskon (%). Minta pemilik.', b.nama; end if;
    sumnet := sumnet + (gross - dsc);
    lines := lines || jsonb_build_object('kode', b.kode, 'jumlah', jml, 'isi', isi, 'sat', usat, 'jenis', jns, 'net', gross - dsc, 'dsc', dsc);
  end loop;
  npc := least(greatest(coalesce(t_num(o->>'diskonNotaPersen'), 0), 0), 100);
  if npc > 0 then nd := round(sumnet * npc / 100); else nd := greatest(coalesce(round(t_num(o->>'diskonNota')), 0), 0); end if;
  nd := least(nd, sumnet);
  if nd > 0 and not t_iz('harga') then raise exception 'Anda tidak punya izin memberi diskon. Minta pemilik.'; end if;
  rest := nd;
  for i in 0 .. n - 1 loop
    l := lines -> i;
    if i = n - 1 then alloc := rest; else alloc := case when sumnet > 0 then round(nd * (l->>'net')::numeric / sumnet) else 0 end; alloc := least(alloc, rest); end if;
    rest := rest - alloc;
    fin := (l->>'net')::numeric - alloc; sumfin := sumfin + fin; totdis := totdis + (l->>'dsc')::numeric + alloc;
    lines := jsonb_set(lines, array[i::text], l || jsonb_build_object('fin', fin, 'alloc', alloc));
  end loop;
  total := sumfin;
  if coalesce(o->>'ppn', '') in ('1', 'true') then select coalesce(ppn, 0) into ppnp from stores where id = sid; end if;
  ppnv := round(total * ppnp / 100);
  ongk := greatest(0, round(coalesce(t_num(o->>'ongkir'), 0)));
  antr := case when o->>'antar' = 'Antar' then 'Antar' else '' end;
  total := total + ppnv + ongk;
  dp := case when metode = 'Kredit' then round(coalesce(t_num(o->>'dp'), 0)) else total end;
  if dp < 0 or dp > total then raise exception 'Uang muka tidak boleh lebih dari total'; end if;
  sisa := total - dp;
  if metode = 'Kredit' and sisa > 0 and cust.id is not null and cust.plafon > 0 then
    piu := t_piutang_pel(sid, cust.nama);
    if piu + sisa > cust.plafon then
      if t_iz('kredit') then perform t_audit(sid, 'Lewat batas kredit', cust.nama, 'Piutang Rp ' || round(piu) || ' + nota Rp ' || round(sisa) || ' > batas Rp ' || round(cust.plafon));
      else raise exception 'Melebihi batas kredit % (batas Rp %, piutang sekarang Rp %, nota ini Rp %). Minta pemilik.', cust.nama, round(cust.plafon), round(piu), round(sisa); end if;
    end if;
  end if;
  if sisa > 0 then
    tmp := case when o->>'tempo' ~ '^\d{4}-\d{2}-\d{2}$' then (o->>'tempo')::date else tg + coalesce(nullif(cust.tempo, 0), 30) end;
  end if;
  nomor := t_nomor(sid, 'penjualan', 'INV-', tg);
  if totdis > 0 then perform t_audit(sid, 'Diskon penjualan', nomor, 'Diskon Rp ' || totdis); end if;
  if hchg then perform t_audit(sid, 'Harga jual diubah di nota', nomor, ''); end if;
  for i in 0 .. n - 1 loop
    l := lines -> i;
    bq := (l->>'jumlah')::numeric * (l->>'isi')::numeric;
    insert into keluar(store_id, tgl, kode, jumlah, jenis, harga, petugas, ref, client_id, sat, isi, diskon)
    values (sid, tg, l->>'kode', bq, l->>'jenis', (l->>'fin')::numeric / bq, pt, nomor, t_cid(cid, i + 1), l->>'sat', (l->>'isi')::numeric, (l->>'dsc')::numeric + (l->>'alloc')::numeric);
  end loop;
  insert into penjualan(store_id, no, tgl, pelanggan, alamat, metode, total, dp, tempo, petugas, client_id, ongkir, antar, diskon, ppn, ppn_persen)
  values (sid, nomor, tg, pnm, alm, metode, total, dp, tmp, pt, cid, ongk, antr, totdis, ppnv, ppnp);
  if pnm <> '' then
    insert into pelanggan(store_id, nama, tel, alamat) values (sid, left(pnm, 80), tl, alm)
    on conflict (store_id, lower(nama)) do update set alamat = case when excluded.alamat <> '' then excluded.alamat else pelanggan.alamat end,
      tel = case when excluded.tel <> '' then excluded.tel else pelanggan.tel end;
  end if;
  return nomor;
end $$;

create or replace function t_bayar(sid uuid, o jsonb, pt text, cid text) returns void language plpgsql as $$
declare jml numeric := round(coalesce(t_num(o->>'jumlah'), 0)); metode text := case when o->>'metode' = 'Transfer' then 'Transfer' when o->>'metode' = 'QRIS' then 'QRIS' else 'Tunai' end; nota jsonb;
begin
  perform t_tgl(o->>'tgl');
  if not (jml > 0) then raise exception 'Jumlah pembayaran harus lebih dari 0'; end if;
  nota := t_find(t_json_nota(sid), o->>'no');
  if nota is null then raise exception 'Nota tidak ditemukan: %', coalesce(o->>'no', ''); end if;
  if (nota->>'batal')::boolean then raise exception 'Nota % sudah dibatalkan', o->>'no'; end if;
  if jml > (nota->>'sisa')::numeric + 0.5 then raise exception 'Pembayaran melebihi sisa tagihan (Rp %)', round((nota->>'sisa')::numeric); end if;
  insert into bayar(store_id, tgl, no, jumlah, metode, petugas, catatan, client_id)
  values (sid, t_tgl(o->>'tgl'), nota->>'no', jml, metode, pt, left(coalesce(o->>'catatan', ''), 120), cid);
end $$;

create or replace function t_batal(sid uuid, o jsonb, own boolean) returns void language plpgsql as $$
declare nota jsonb := t_find(t_json_nota(sid), o->>'no'); c int;
begin
  if not (own or t_iz('batal')) then raise exception 'Anda tidak punya izin membatalkan nota. Minta pemilik.'; end if;
  if nota is null then raise exception 'Nota tidak ditemukan'; end if;
  if (nota->>'batal')::boolean then raise exception 'Nota sudah dibatalkan'; end if;
  if (nota->>'cicil')::numeric > 0 then raise exception 'Nota ini sudah punya pembayaran cicilan. Tidak bisa dibatalkan otomatis.'; end if;
  if exists (select 1 from retur where store_id = sid and ref = nota->>'no') then raise exception 'Nota ini sudah pernah diretur. Tidak bisa dibatalkan otomatis.'; end if;
  delete from keluar where store_id = sid and ref = nota->>'no';
  get diagnostics c = row_count;
  if c = 0 then raise exception 'Barang nota ini tidak ditemukan. Tidak bisa dibatalkan otomatis.'; end if;
  update penjualan set status = 'Batal' where store_id = sid and no = nota->>'no';
end $$;

-- ---- pembelian ----
create or replace function t_beli(sid uuid, o jsonb, pt text, cid text) returns text language plpgsql as $$
declare
  tg date := t_tgl(o->>'tgl'); items jsonb := coalesce(o->'items', '[]'); n int := jsonb_array_length(coalesce(o->'items', '[]'));
  metode text; sp supplier; pnm text; total numeric := 0; dp numeric; sisa numeric; tmp date; nomor text;
  i int; it jsonb; b barang; jml numeric; hrg numeric; lines jsonb := '[]'; l jsonb; usat text;
begin
  if n = 0 then raise exception 'Pembelian kosong: tambahkan barang dulu'; end if;
  if n > 40 then raise exception 'Maksimal 40 barang per pembelian'; end if;
  metode := case o->>'metode' when 'Tunai' then 'Tunai' when 'Transfer' then 'Transfer' when 'Tempo' then 'Tempo' else null end;
  if metode is null then raise exception 'Metode bayar tidak valid'; end if;
  select * into sp from supplier where store_id = sid and lower(supplier.nama) = lower(btrim(coalesce(o->>'supplier', '')));
  pnm := case when sp.id is not null then sp.nama else btrim(coalesce(o->>'supplier', '')) end;
  if pnm = '' then raise exception 'Nama supplier wajib diisi'; end if;
  for i in 0 .. n - 1 loop
    it := items -> i;
    if it ? 'baru' and jsonb_typeof(it->'baru') = 'object' and not exists (select 1 from barang x where x.store_id = sid and upper(btrim(x.kode)) = upper(btrim(coalesce(it->>'kode', '')))) then
      if btrim(coalesce(it->>'kode', '')) = '' or btrim(coalesce(it#>>'{baru,nama}', '')) = '' then raise exception 'Barang baru: kode dan nama wajib diisi'; end if;
      insert into barang(store_id, kode, nama, kat, satuan, hb, he, hg, min, sup, awal)
      values (sid, upper(btrim(it->>'kode')), left(btrim(it#>>'{baru,nama}'), 80), left(coalesce(it#>>'{baru,kat}', ''), 40), left(coalesce(nullif(it#>>'{baru,satuan}', ''), 'pcs'), 20),
        coalesce(t_num(it->>'harga'), 0), coalesce(t_num(it#>>'{baru,he}'), 0), coalesce(t_num(it#>>'{baru,hg}'), 0), coalesce(t_num(it#>>'{baru,min}'), 0), pnm, 0);
    end if;
    b := t_barang(sid, it->>'kode');
    jml := coalesce(t_num(it->>'jumlah'), 0); hrg := coalesce(t_num(it->>'harga'), 0);
    if not (jml > 0) then raise exception 'Jumlah % harus lebih dari 0', b.kode; end if;
    if not (hrg > 0) then raise exception 'Harga beli % harus lebih dari 0', b.kode; end if;
    total := total + round(jml * hrg);
    usat := btrim(coalesce(it->>'sat', ''));
    if usat <> '' and b.sat2 <> '' and lower(usat) = lower(b.sat2) and b.isi2 > 1 then jml := jml * b.isi2; hrg := hrg / b.isi2; end if;
    lines := lines || jsonb_build_object('kode', b.kode, 'jumlah', jml, 'harga', hrg);
  end loop;
  dp := case when metode = 'Tempo' then round(coalesce(t_num(o->>'dp'), 0)) else total end;
  if dp < 0 or dp > total then raise exception 'Uang muka tidak boleh lebih dari total'; end if;
  sisa := total - dp;
  if sisa > 0 then
    tmp := case when o->>'tempo' ~ '^\d{4}-\d{2}-\d{2}$' then (o->>'tempo')::date else tg + coalesce(nullif(sp.tempo, 0), 30) end;
  end if;
  insert into supplier(store_id, nama) values (sid, left(pnm, 80)) on conflict (store_id, lower(nama)) do nothing;
  nomor := t_nomor(sid, 'pembelian', 'BL-', tg);
  for i in 0 .. n - 1 loop
    l := lines -> i;
    insert into masuk(store_id, tgl, kode, jumlah, harga, sup, ref, petugas, client_id)
    values (sid, tg, l->>'kode', (l->>'jumlah')::numeric, (l->>'harga')::numeric, pnm, nomor, pt, t_cid(cid, i + 1));
  end loop;
  insert into pembelian(store_id, no, tgl, supplier, metode, total, dp, tempo, petugas, notasup, client_id)
  values (sid, nomor, tg, pnm, metode, total, dp, tmp, pt, left(coalesce(o->>'notaSup', ''), 40), cid);
  return nomor;
end $$;

create or replace function t_bayarh(sid uuid, o jsonb, pt text, cid text, own boolean) returns void language plpgsql as $$
declare jml numeric := round(coalesce(t_num(o->>'jumlah'), 0)); metode text := case when o->>'metode' = 'Transfer' then 'Transfer' else 'Tunai' end; nota jsonb;
begin
  if not own then raise exception 'Hanya pemilik yang boleh mencatat pembayaran hutang'; end if;
  perform t_tgl(o->>'tgl');
  if not (jml > 0) then raise exception 'Jumlah pembayaran harus lebih dari 0'; end if;
  nota := t_find(t_json_beli(sid), o->>'no');
  if nota is null then raise exception 'Pembelian tidak ditemukan: %', coalesce(o->>'no', ''); end if;
  if (nota->>'batal')::boolean then raise exception 'Pembelian % sudah dibatalkan', o->>'no'; end if;
  if jml > (nota->>'sisa')::numeric + 0.5 then raise exception 'Pembayaran melebihi sisa hutang (Rp %)', round((nota->>'sisa')::numeric); end if;
  insert into bayarh(store_id, tgl, no, jumlah, metode, petugas, catatan, client_id)
  values (sid, t_tgl(o->>'tgl'), nota->>'no', jml, metode, pt, left(coalesce(o->>'catatan', ''), 120), cid);
end $$;

create or replace function t_batalbeli(sid uuid, o jsonb, own boolean) returns void language plpgsql as $$
declare nota jsonb := t_find(t_json_beli(sid), o->>'no'); c int;
begin
  if not own then raise exception 'Hanya pemilik yang boleh membatalkan pembelian'; end if;
  if nota is null then raise exception 'Pembelian tidak ditemukan'; end if;
  if (nota->>'batal')::boolean then raise exception 'Pembelian sudah dibatalkan'; end if;
  if (nota->>'cicil')::numeric > 0 then raise exception 'Pembelian ini sudah punya pembayaran cicilan. Tidak bisa dibatalkan otomatis.'; end if;
  if exists (select 1 from retur where store_id = sid and ref = nota->>'no') then raise exception 'Pembelian ini sudah pernah diretur. Tidak bisa dibatalkan otomatis.'; end if;
  delete from masuk where store_id = sid and ref = nota->>'no';
  get diagnostics c = row_count;
  if c = 0 then raise exception 'Barang pembelian ini tidak ditemukan. Tidak bisa dibatalkan otomatis.'; end if;
  update pembelian set status = 'Batal' where store_id = sid and no = nota->>'no';
end $$;

create or replace function t_biaya(sid uuid, o jsonb, pt text, cid text, own boolean) returns void language plpgsql as $$
declare jml numeric := round(coalesce(t_num(o->>'jumlah'), 0)); kat text := left(btrim(coalesce(o->>'kategori', '')), 40);
begin
  if not (own or t_iz('biaya')) then raise exception 'Anda tidak punya izin mencatat biaya. Minta pemilik.'; end if;
  if kat = '' then raise exception 'Kategori biaya wajib diisi'; end if;
  if not (jml > 0) then raise exception 'Jumlah biaya harus lebih dari 0'; end if;
  insert into biaya(store_id, tgl, kategori, ket, jumlah, metode, petugas, client_id)
  values (sid, t_tgl(o->>'tgl'), kat, left(coalesce(o->>'ket', ''), 120), jml, case when o->>'metode' = 'Transfer' then 'Transfer' else 'Tunai' end, pt, cid);
end $$;

-- ---- rincian nota dan retur ----
create or replace function t_items(sid uuid, pj text, nomor text) returns jsonb language plpgsql stable as $$
declare res jsonb;
begin
  if pj = 'jual' then
    select coalesce(jsonb_agg(jsonb_build_object('kode', x.k, 'nama', coalesce(b.nama, x.k), 'satuan', coalesce(b.satuan, ''),
      'jumlah', round(x.jml, 3), 'harga', case when x.jml <> 0 then x.nilai / x.jml else 0 end, 'retur', round(x.ret, 3), 'jenis', coalesce(x.jn, 'Eceran'), 'sat', coalesce(x.st, ''), 'isi', coalesce(x.isi, 1), 'diskon', round(coalesce(x.dsc, 0))) order by x.k), '[]') into res
    from (select upper(trim(kode)) k, sum(case when ref = nomor then jumlah else 0 end) jml, sum(case when ref = nomor then jumlah * harga else 0 end) nilai,
                 sum(case when ref = 'R:' || nomor then -jumlah else 0 end) ret, max(case when ref = nomor then jenis end) jn,
                 max(case when ref = nomor then sat end) st, max(case when ref = nomor then isi end) isi, sum(case when ref = nomor then diskon else 0 end) dsc
          from keluar where store_id = sid and ref in (nomor, 'R:' || nomor) group by 1) x
    left join barang b on b.store_id = sid and upper(trim(b.kode)) = x.k;
  else
    select coalesce(jsonb_agg(jsonb_build_object('kode', x.k, 'nama', coalesce(b.nama, x.k), 'satuan', coalesce(b.satuan, ''),
      'jumlah', round(x.jml, 3), 'harga', case when x.jml <> 0 then x.nilai / x.jml else 0 end, 'retur', round(x.ret, 3), 'jenis', '') order by x.k), '[]') into res
    from (select upper(trim(kode)) k, sum(case when ref = nomor then jumlah else 0 end) jml, sum(case when ref = nomor then jumlah * harga else 0 end) nilai,
                 sum(case when ref = 'R:' || nomor then -jumlah else 0 end) ret
          from masuk where store_id = sid and ref in (nomor, 'R:' || nomor) group by 1) x
    left join barang b on b.store_id = sid and upper(trim(b.kode)) = x.k;
  end if;
  return res;
end $$;

create or replace function t_detail(sid uuid, o jsonb, own boolean) returns jsonb language plpgsql stable as $$
declare jual boolean := coalesce(o->>'jenis', 'jual') <> 'beli'; n jsonb; pihak text; tl text := ''; al text := ''; pa text := ''; pj penjualan;
begin
  if not jual and not own then raise exception 'Rincian pembelian hanya untuk pemilik'; end if;
  n := t_find(case when jual then t_json_nota(sid) else t_json_beli(sid) end, o->>'no');
  if n is null then raise exception 'Nota tidak ditemukan: %', coalesce(o->>'no', ''); end if;
  pihak := case when jual then n->>'pelanggan' else n->>'supplier' end;
  if jual then al := coalesce(n->>'alamat', ''); select coalesce(p.tel, ''), coalesce(p.alamat, '') into tl, pa from pelanggan p where p.store_id = sid and lower(p.nama) = lower(pihak);
  else select coalesce(p.tel, '') into tl from supplier p where p.store_id = sid and lower(p.nama) = lower(pihak); end if;
  if jual then select * into pj from penjualan where store_id = sid and no = n->>'no'; end if;
  return jsonb_build_object('diskon', coalesce(pj.diskon, 0), 'ppn', coalesce(pj.ppn, 0), 'ppnPersen', coalesce(pj.ppn_persen, 0), 'no', n->>'no', 'jenis', case when jual then 'jual' else 'beli' end, 'tgl', n->>'tgl', 'jam', n->>'jam', 'pihak', pihak, 'tel', coalesce(tl, ''), 'alamat', case when coalesce(al, '') = '' then coalesce(pa, '') else al end,
    'metode', n->>'metode', 'total', (n->>'total')::numeric, 'dp', (n->>'dp')::numeric, 'cicil', (n->>'cicil')::numeric, 'sisa', (n->>'sisa')::numeric,
    'tempo', n->>'tempo', 'batal', (n->>'batal')::boolean, 'ongkir', coalesce((n->>'ongkir')::numeric, 0), 'antar', coalesce(n->>'antar', ''), 'items', t_items(sid, case when jual then 'jual' else 'beli' end, n->>'no'));
end $$;

create or replace function t_retur(sid uuid, o jsonb, pt text, cid text, own boolean) returns text language plpgsql as $$
declare
  tg date := t_tgl(o->>'tgl'); jual boolean := o->>'jenis' = 'jual'; cara text := coalesce(o->>'cara', ''); d jsonb; its jsonb;
  it jsonb; x jsonb; jml numeric; maks numeric; lines jsonb := '[]'; l jsonb; nilai numeric := 0; potong numeric := 0; kembali numeric;
  rno text; i int := 0; ket text := ''; pihak text;
begin
  if not (own or (t_iz('batal') and o->>'jenis' = 'jual')) then raise exception 'Anda tidak punya izin mencatat retur. Minta pemilik.'; end if;
  if not jual and o->>'jenis' <> 'beli' then raise exception 'Jenis retur tidak valid'; end if;
  if cara not in (case when jual then 'Piutang' else 'Hutang' end, 'Tunai', 'Transfer') then raise exception 'Cara pengembalian tidak valid'; end if;
  d := t_detail(sid, jsonb_build_object('no', o->>'no', 'jenis', o->>'jenis'), true);
  if (d->>'batal')::boolean then raise exception 'Nota % sudah dibatalkan', d->>'no'; end if;
  its := d->'items';
  if jsonb_array_length(its) = 0 then raise exception 'Barang nota ini tidak ditemukan. Retur tidak bisa dicatat otomatis.'; end if;
  pihak := d->>'pihak';
  for it in select * from jsonb_array_elements(coalesce(o->'items', '[]')) loop
    jml := coalesce(t_num(it->>'jumlah'), 0);
    if not (jml > 0) then continue; end if;
    select e into x from jsonb_array_elements(its) e where e->>'kode' = upper(btrim(it->>'kode')) limit 1;
    if x is null then raise exception 'Barang % tidak ada di nota ini', it->>'kode'; end if;
    maks := round(((x->>'jumlah')::numeric - (x->>'retur')::numeric), 3);
    if jml > maks + 0.000000001 then raise exception 'Retur % melebihi jumlah yang bisa dikembalikan (maksimal %)', x->>'nama', maks; end if;
    lines := lines || jsonb_build_object('kode', x->>'kode', 'nama', x->>'nama', 'jml', jml, 'harga', (x->>'harga')::numeric, 'jenis', x->>'jenis');
    nilai := nilai + round(jml * (x->>'harga')::numeric);
  end loop;
  if jsonb_array_length(lines) = 0 then raise exception 'Isi jumlah barang yang diretur'; end if;
  kembali := nilai;
  if cara in ('Piutang', 'Hutang') then potong := least(nilai, round((d->>'sisa')::numeric)); kembali := nilai - potong; end if;
  rno := t_nomor(sid, 'retur', 'RT-', tg);
  for l in select * from jsonb_array_elements(lines) loop
    i := i + 1;
    if jual then
      insert into keluar(store_id, tgl, kode, jumlah, jenis, harga, petugas, ref, client_id)
      values (sid, tg, l->>'kode', -(l->>'jml')::numeric, coalesce(nullif(l->>'jenis', ''), 'Eceran'), (l->>'harga')::numeric, pt, 'R:' || (d->>'no'), t_cid(cid, i));
    else
      insert into masuk(store_id, tgl, kode, jumlah, harga, sup, ref, petugas, client_id)
      values (sid, tg, l->>'kode', -(l->>'jml')::numeric, (l->>'harga')::numeric, pihak, 'R:' || (d->>'no'), pt, t_cid(cid, i));
    end if;
    ket := ket || case when ket = '' then '' else ', ' end || (l->>'nama') || ' x' || (l->>'jml');
  end loop;
  if potong > 0 then
    if jual then insert into bayar(store_id, tgl, no, jumlah, metode, petugas, catatan) values (sid, tg, d->>'no', potong, 'Retur', pt, 'Retur ' || rno);
    else insert into bayarh(store_id, tgl, no, jumlah, metode, petugas, catatan) values (sid, tg, d->>'no', potong, 'Retur', pt, 'Retur ' || rno); end if;
  end if;
  insert into retur(store_id, tgl, no, jenis, ref, nilai, cara, tunai, petugas, barang, client_id)
  values (sid, tg, rno, case when jual then 'Jual' else 'Beli' end, d->>'no', nilai, cara, kembali, pt, ket, cid);
  perform t_audit(sid, 'Retur', coalesce(o->>'no', ''), 'Retur ' || case when jual then 'penjualan' else 'pembelian' end || ' Rp ' || round(nilai));
  return rno;
end $$;

create or replace function t_antar(sid uuid, o jsonb) returns void language plpgsql as $$
begin
  update penjualan set antar = 'Terkirim' where store_id = sid and no = o->>'no' and antar = 'Antar' and status <> 'Batal';
  if not found then raise exception 'Nota tidak ditemukan atau tidak perlu diantar'; end if;
end $$;

-- =====================================================================
-- LAPORAN KEUANGAN (hanya pemilik)
-- =====================================================================

-- v27: data tambahan untuk laporan keuangan lengkap (neraca, aging, penjualan per kategori, dll)
create or replace function t_laporan_ahli(sid uuid, dari date, sampai date) returns jsonb language plpgsql stable as $$
declare
  rp jsonb; st jsonb; len int; ppnt numeric; dist numeric; pd date; ps date; prev jsonb; kum jsonb; nota jsonb; beli jsonb; bya jsonb; piu jsonb; hut jsonb; stok jsonb; kat jsonb; pel jsonb;
begin
  len := sampai - dari + 1; ps := dari - 1; pd := ps - (len - 1);
  rp := t_replay(sid, dari, sampai);
  prev := t_laporan(sid, jsonb_build_object('dari', t_ymd(pd), 'sampai', t_ymd(ps)), true);
  kum := t_laporan(sid, jsonb_build_object('dari', '2000-01-01', 'sampai', t_ymd(greatest(sampai, current_date))), true);
  select coalesce(jsonb_agg(x order by x->>'tgl', x->>'no'), '[]') into nota from (select x from jsonb_array_elements(t_json_nota(sid)) x
     where (x->>'tgl') between t_ymd(dari) and t_ymd(sampai) limit 3000) z;
  select coalesce(jsonb_agg(x order by x->>'tgl', x->>'no'), '[]') into beli from (select x from jsonb_array_elements(t_json_beli(sid)) x
     where (x->>'tgl') between t_ymd(dari) and t_ymd(sampai) limit 3000) z;
  select coalesce(jsonb_agg(jsonb_build_object('tgl', t_ymd(tgl), 'kat', kategori, 'ket', ket, 'jumlah', jumlah, 'metode', metode, 'petugas', petugas) order by tgl, id), '[]') into bya
    from (select * from biaya where store_id = sid and tgl between dari and sampai limit 3000) b;
  select coalesce(jsonb_agg(jsonb_build_object('no', x->>'no', 'tgl', x->>'tgl', 'pihak', x->>'pelanggan', 'tempo', x->>'tempo', 'total', (x->>'total')::numeric, 'sisa', (x->>'sisa')::numeric) order by x->>'tgl'), '[]') into piu
    from jsonb_array_elements(t_json_nota(sid)) x where (x->>'sisa')::numeric > 0;
  select coalesce(jsonb_agg(jsonb_build_object('no', x->>'no', 'tgl', x->>'tgl', 'pihak', x->>'supplier', 'tempo', x->>'tempo', 'total', (x->>'total')::numeric, 'sisa', (x->>'sisa')::numeric) order by x->>'tgl'), '[]') into hut
    from jsonb_array_elements(t_json_beli(sid)) x where (x->>'sisa')::numeric > 0;
  st := t_replay(sid, null, null)->'st';
  select coalesce(jsonb_agg(jsonb_build_object('kode', b.kode, 'nama', b.nama, 'kat', b.kat, 'satuan', b.satuan, 'min', b.min,
      'qty', round(coalesce((st->upper(trim(b.kode))->>'q')::numeric, 0), 3), 'avg', round(coalesce((st->upper(trim(b.kode))->>'avg')::numeric, 0)),
      'nilai', round(greatest(coalesce((st->upper(trim(b.kode))->>'q')::numeric, 0), 0) * coalesce((st->upper(trim(b.kode))->>'avg')::numeric, 0))) order by b.nama), '[]') into stok
    from barang b where b.store_id = sid;
  select coalesce(jsonb_agg(jsonb_build_object('kat', k, 'qty', round(q, 3), 'omzet', round(o), 'laba', round(l)) order by o desc), '[]') into kat
    from (select coalesce(nullif(b.kat, ''), 'Tanpa kategori') k, sum((v->>'qty')::numeric) q, sum((v->>'omzet')::numeric) o, sum((v->>'laba')::numeric) l
          from jsonb_each(rp->'item') e(key, v) left join barang b on b.store_id = sid and upper(trim(b.kode)) = e.key group by 1) z;
  select coalesce(jsonb_agg(jsonb_build_object('nama', case when nm = '' then 'Pembeli umum' else nm end, 'nota', n, 'total', round(t)) order by t desc), '[]') into pel
    from (select pelanggan nm, count(*) n, sum(total - ongkir) t from penjualan where store_id = sid and status <> 'Batal' and tgl between dari and sampai group by 1) z;
  select coalesce(sum(ppn), 0), coalesce(sum(diskon), 0) into ppnt, dist from penjualan where store_id = sid and status <> 'Batal' and tgl between dari and sampai;
  return jsonb_build_object('ppnTotal', round(ppnt), 'diskonTotal', round(dist), 'nota', nota, 'beli', beli, 'biayaList', bya, 'piutangList', piu, 'hutangList', hut, 'stok', stok, 'kategori', kat, 'pelAll', pel,
    'sebelum', jsonb_build_object('dari', t_ymd(pd), 'sampai', t_ymd(ps), 'omzet', prev->'omzet', 'hpp', prev->'hpp', 'labaKotor', prev->'labaKotor', 'biaya', prev->'biaya',
       'selisihOpname', prev->'selisihOpname', 'labaBersih', prev->'labaBersih', 'kasMasuk', prev->'kasMasuk', 'kasKeluar', prev->'kasKeluar', 'kasBersih', prev->'kasBersih', 'jmlNota', prev->'jmlNota'),
    'kum', jsonb_build_object('labaBersih', kum->'labaBersih', 'kasBersih', kum->'kasBersih'));
end $$;

create or replace function t_laporan(sid uuid, o jsonb, own boolean) returns jsonb language plpgsql stable as $$
declare
  dari date; sampai date; rp jsonb; omzet numeric; hpp numeric; opnv numeric; kasm numeric; kask numeric;
  hasil jsonb; jml int; piu numeric; hut numeric; rj numeric := 0; rb numeric := 0; byy numeric := 0; r record;
  kat jsonb; untung jsonb; laku jsonb; harian jsonb; lk numeric; itemall jsonb; pelj jsonb;
begin
  if not (own or t_iz('laporan')) then raise exception 'Laporan keuangan hanya untuk pemilik atau petugas yang diberi izin'; end if;
  if (o->>'dari') is null or (o->>'sampai') is null or (o->>'dari') !~ '^\d{4}-\d{2}-\d{2}$' or (o->>'sampai') !~ '^\d{4}-\d{2}-\d{2}$' then raise exception 'Rentang tanggal tidak valid'; end if;
  dari := t_tgl(o->>'dari'); sampai := t_tgl(o->>'sampai');
  if dari > sampai then raise exception 'Rentang tanggal tidak valid'; end if;
  rp := t_replay(sid, dari, sampai);
  omzet := (rp->>'omzet')::numeric; hpp := (rp->>'hpp')::numeric; opnv := (rp->>'opnv')::numeric; kasm := (rp->>'kasm')::numeric; kask := (rp->>'kask')::numeric;
  select count(*) filter (where status <> 'Batal' and tgl between dari and sampai), coalesce(sum(dp) filter (where status <> 'Batal' and tgl between dari and sampai), 0)
    into jml, lk from penjualan where store_id = sid;
  kasm := kasm + lk;
  select coalesce(sum(e), 0) into piu from (select (x->>'sisa')::numeric e from jsonb_array_elements(t_json_nota(sid)) x) y;
  select coalesce(sum(e), 0) into hut from (select (x->>'sisa')::numeric e from jsonb_array_elements(t_json_beli(sid)) x) y;
  select coalesce(sum(dp), 0) into lk from pembelian where store_id = sid and status <> 'Batal' and tgl between dari and sampai;
  kask := kask + lk;
  select coalesce(sum(jumlah), 0) into lk from bayar where store_id = sid and metode <> 'Retur' and tgl between dari and sampai; kasm := kasm + lk;
  select coalesce(sum(jumlah), 0) into lk from bayarh where store_id = sid and metode <> 'Retur' and tgl between dari and sampai; kask := kask + lk;
  for r in select jenis, nilai, tunai from retur where store_id = sid and tgl between dari and sampai loop
    if r.jenis = 'Jual' then rj := rj + r.nilai; kask := kask + r.tunai; else rb := rb + r.nilai; kasm := kasm + r.tunai; end if;
  end loop;
  select coalesce(sum(jumlah), 0) into byy from biaya where store_id = sid and tgl between dari and sampai;
  select coalesce(jsonb_agg(jsonb_build_object('kat', k, 'jumlah', round(j)) order by j desc), '[]') into kat
    from (select kategori k, sum(jumlah) j from biaya where store_id = sid and tgl between dari and sampai group by 1) z;
  kask := kask + byy;
  select coalesce(jsonb_agg(jsonb_build_object('kode', v->>'kode', 'nama', v->>'nama', 'qty', round((v->>'qty')::numeric, 3), 'omzet', round((v->>'omzet')::numeric), 'laba', round((v->>'laba')::numeric)) order by (v->>'laba')::numeric desc), '[]') into untung
    from (select value v from jsonb_each(rp->'item') order by (value->>'laba')::numeric desc limit 5) z;
  select coalesce(jsonb_agg(jsonb_build_object('kode', v->>'kode', 'nama', v->>'nama', 'qty', round((v->>'qty')::numeric, 3), 'omzet', round((v->>'omzet')::numeric), 'laba', round((v->>'laba')::numeric)) order by (v->>'qty')::numeric desc), '[]') into laku
    from (select value v from jsonb_each(rp->'item') order by (value->>'qty')::numeric desc limit 5) z;
  select coalesce(jsonb_agg(jsonb_build_object('kode', v->>'kode', 'nama', v->>'nama', 'qty', round((v->>'qty')::numeric, 3), 'omzet', round((v->>'omzet')::numeric), 'laba', round((v->>'laba')::numeric)) order by (v->>'laba')::numeric desc), '[]') into itemall
    from (select value v from jsonb_each(rp->'item')) z;
  select coalesce(jsonb_agg(jsonb_build_object('nama', case when nm = '' then 'Pembeli umum' else nm end, 'nota', n, 'total', round(t)) order by t desc), '[]') into pelj
    from (select pelanggan nm, count(*) n, sum(total - ongkir) t from penjualan where store_id = sid and status <> 'Batal' and tgl between dari and sampai group by 1 order by 3 desc limit 15) z;
  select coalesce(jsonb_agg(jsonb_build_object('tgl', key, 'omzet', round((value->>'omzet')::numeric), 'laba', round((value->>'laba')::numeric)) order by key), '[]') into harian from jsonb_each(rp->'harian');
  hasil := jsonb_build_object('dari', t_ymd(dari), 'sampai', t_ymd(sampai), 'ditutup', '', 'returJual', round(rj), 'returBeli', round(rb),
    'omzet', round(omzet), 'hpp', round(hpp), 'labaKotor', round(omzet - hpp), 'margin', case when omzet > 0 then round((omzet - hpp) / omzet * 1000) / 10 else 0 end,
    'biaya', round(byy), 'biayaKat', kat, 'selisihOpname', round(opnv), 'labaBersih', round(omzet - hpp + opnv - byy),
    'kasMasuk', round(kasm), 'kasKeluar', round(kask), 'kasBersih', round(kasm - kask), 'piutang', round(piu), 'hutang', round(hut), 'jmlNota', jml,
    'untung', untung, 'laku', laku, 'harian', harian, 'itemAll', itemall, 'pelanggan', pelj);
  if coalesce(o->>'ahli', '') = '1' then hasil := hasil || t_laporan_ahli(sid, dari, sampai); end if;
  return hasil;
end $$;

-- =====================================================================
-- DATA MASTER: barang, pelanggan, supplier, barcode, toko
-- =====================================================================
create or replace function t_simpan_barang(sid uuid, o jsonb) returns void language plpgsql as $$
declare kd text := upper(btrim(coalesce(o->>'kode', ''))); nm text := btrim(coalesce(o->>'nama', '')); ada boolean; ubah boolean := coalesce((o->>'ubah')::boolean, false);
  ob barang; chg text := '';
  s2 text := left(btrim(coalesce(o->>'sat2', '')), 20); i2 numeric := coalesce(t_num(o->>'isi2'), 1);
begin
  if kd = '' or nm = '' then raise exception 'Kode dan nama wajib diisi'; end if;
  if s2 <> '' and not (i2 > 1) then raise exception 'Isi satuan besar harus lebih dari 1'; end if;
  if s2 = '' then i2 := 1; end if;
  select exists (select 1 from barang where store_id = sid and upper(btrim(kode)) = kd) into ada;
  if ada and not ubah then raise exception 'Kode sudah dipakai'; end if;
  if not ada and ubah then raise exception 'Barang tidak ditemukan'; end if;
  if ada then
    select * into ob from barang where store_id = sid and upper(btrim(kode)) = kd;
    update barang set nama = nm, kat = left(coalesce(o->>'kat', ''), 40), satuan = left(coalesce(nullif(o->>'satuan', ''), 'pcs'), 20),
      hb = coalesce(t_num(o->>'hb'), 0), he = coalesce(t_num(o->>'he'), 0), hg = coalesce(t_num(o->>'hg'), 0), min = coalesce(t_num(o->>'min'), 0), sup = left(coalesce(o->>'sup', ''), 80),
      sat2 = s2, isi2 = i2, he2 = case when s2 = '' then 0 else coalesce(t_num(o->>'he2'), 0) end, hg2 = case when s2 = '' then 0 else coalesce(t_num(o->>'hg2'), 0) end
    where store_id = sid and upper(btrim(kode)) = kd;
    if ob.hb <> coalesce(t_num(o->>'hb'), 0) then chg := chg || ' beli ' || round(ob.hb) || ' ke ' || round(coalesce(t_num(o->>'hb'), 0)) || ';'; end if;
    if ob.he <> coalesce(t_num(o->>'he'), 0) then chg := chg || ' eceran ' || round(ob.he) || ' ke ' || round(coalesce(t_num(o->>'he'), 0)) || ';'; end if;
    if ob.hg <> coalesce(t_num(o->>'hg'), 0) then chg := chg || ' grosir ' || round(ob.hg) || ' ke ' || round(coalesce(t_num(o->>'hg'), 0)) || ';'; end if;
    if chg <> '' then perform t_audit(sid, 'Ubah harga barang', kd, btrim(chg)); end if;
  else
    insert into barang(store_id, kode, nama, kat, satuan, hb, he, hg, min, sup, awal, sat2, isi2, he2, hg2)
    values (sid, kd, nm, left(coalesce(o->>'kat', ''), 40), left(coalesce(nullif(o->>'satuan', ''), 'pcs'), 20), coalesce(t_num(o->>'hb'), 0), coalesce(t_num(o->>'he'), 0),
      coalesce(t_num(o->>'hg'), 0), coalesce(t_num(o->>'min'), 0), left(coalesce(o->>'sup', ''), 80), coalesce(t_num(o->>'awal'), 0),
      s2, i2, case when s2 = '' then 0 else coalesce(t_num(o->>'he2'), 0) end, case when s2 = '' then 0 else coalesce(t_num(o->>'hg2'), 0) end);
  end if;
end $$;

create or replace function t_simpan_pelanggan(sid uuid, o jsonb, own boolean) returns void language plpgsql as $$
declare nm text := btrim(coalesce(o->>'nama', ''));
begin
  if not own then raise exception 'Hanya pemilik yang boleh mengubah data pelanggan'; end if;
  if nm = '' then raise exception 'Nama pelanggan wajib diisi'; end if;
  insert into pelanggan(store_id, nama, tel, alamat, plafon, tempo)
  values (sid, left(nm, 80), left(coalesce(o->>'tel', ''), 40), left(coalesce(o->>'alamat', ''), 160),
    greatest(0, round(coalesce(t_num(o->>'plafon'), 0))), least(365, greatest(0, round(coalesce(t_num(o->>'tempo'), 0)))::int))
  on conflict (store_id, lower(nama)) do update set nama = excluded.nama, tel = excluded.tel, alamat = excluded.alamat,
    plafon = case when o ? 'plafon' then excluded.plafon else pelanggan.plafon end,
    tempo = case when o ? 'tempo' then excluded.tempo else pelanggan.tempo end;
  if o ? 'plafon' then perform t_audit(sid, 'Atur batas kredit', nm, 'Batas Rp ' || greatest(0, round(coalesce(t_num(o->>'plafon'), 0))) || ', tempo ' || coalesce(o->>'tempo', '0') || ' hari'); end if;
end $$;

create or replace function t_simpan_supplier(sid uuid, o jsonb, own boolean) returns void language plpgsql as $$
declare nm text := btrim(coalesce(o->>'nama', ''));
begin
  if not own then raise exception 'Hanya pemilik yang boleh mengubah data supplier'; end if;
  if nm = '' then raise exception 'Nama supplier wajib diisi'; end if;
  insert into supplier(store_id, nama, tel, alamat)
  values (sid, left(nm, 80), left(coalesce(o->>'tel', ''), 40), left(coalesce(o->>'alamat', ''), 160))
  on conflict (store_id, lower(nama)) do update set nama = excluded.nama, tel = excluded.tel, alamat = excluded.alamat;
end $$;

create or replace function t_simpan_barcode(sid uuid, o jsonb) returns void language plpgsql as $$
declare b barang := t_barang(sid, o->>'kode'); bc text := btrim(coalesce(o->>'barcode', ''));
begin
  if bc = '' or length(bc) > 40 then raise exception 'Barcode tidak valid'; end if;
  insert into barcode(store_id, barcode, kode) values (sid, bc, b.kode)
  on conflict (store_id, barcode) do update set kode = excluded.kode;
end $$;

create or replace function t_simpan_toko(sid uuid, o jsonb, own boolean) returns void language plpgsql as $$
begin
  if not own then raise exception 'Hanya pemilik yang boleh mengubah data toko'; end if;
  if btrim(coalesce(o->>'nama', '')) = '' then raise exception 'Nama toko wajib diisi'; end if;
  if btrim(coalesce(o->>'qris', '')) <> '' and btrim(o->>'qris') !~ '^000201' then raise exception 'Kode QRIS tidak valid'; end if;
  if coalesce(t_num(o->>'ppn'), 0) < 0 or coalesce(t_num(o->>'ppn'), 0) > 100 then raise exception 'Persen PPN harus antara 0 dan 100'; end if;
  update stores set nama = left(btrim(o->>'nama'), 80), tagline = left(btrim(coalesce(o->>'tagline', '')), 80), alamat = left(btrim(coalesce(o->>'alamat', '')), 80),
    telepon = left(btrim(coalesce(o->>'telepon', '')), 40), bank = left(btrim(coalesce(o->>'bank', '')), 40),
    norek = left(btrim(coalesce(o->>'norek', '')), 40), atasnama = left(btrim(coalesce(o->>'atasnama', '')), 80), qris = left(btrim(coalesce(o->>'qris', '')), 700),
    ppn = coalesce(t_num(o->>'ppn'), 0)
  where id = sid;
end $$;

create or replace function t_hapus(sid uuid, o jsonb) returns void language plpgsql as $$
declare tb text := o->>'sheet'; rid bigint := t_num(o->>'row'); rf text; c int;
begin
  if tb not in ('masuk', 'keluar', 'opname') then raise exception 'Data ini tidak bisa dihapus dari sini'; end if;
  if rid is null then raise exception 'Baris tidak valid'; end if;
  if tb = 'keluar' then
    select ref into rf from keluar where store_id = sid and id = rid;
    if rf ~ '^(INV-|R:)' then raise exception 'Baris ini bagian dari nota %. Batalkan notanya di tab Jual.', rf; end if;
  elsif tb = 'masuk' then
    select ref into rf from masuk where store_id = sid and id = rid;
    if rf ~ '^(BL-|R:)' then raise exception 'Baris ini bagian dari pembelian %. Batalkan pembelian di tab Beli.', rf; end if;
  end if;
  execute format('delete from %I where store_id = $1 and id = $2', tb) using sid, rid;
  get diagnostics c = row_count;
  if c = 0 then raise exception 'Baris tidak ditemukan'; end if;
end $$;

create or replace function t_hapusbiaya(sid uuid, o jsonb, own boolean) returns void language plpgsql as $$
begin
  if not own then raise exception 'Hanya pemilik yang boleh menghapus biaya'; end if;
  delete from biaya where store_id = sid and id = t_num(o->>'row')::bigint;
end $$;

-- Cadangan: seluruh data toko untuk diunduh pemilik (Excel dibuat di aplikasi)
create or replace function t_cadangan(sid uuid, own boolean) returns jsonb language plpgsql stable as $$
declare r jsonb := '{}'; x jsonb; tb text;
begin
  if not own then raise exception 'Cadangan data hanya untuk pemilik'; end if;
  foreach tb in array array['barang', 'pelanggan', 'supplier', 'penjualan', 'keluar', 'bayar', 'pembelian', 'masuk', 'bayarh', 'biaya', 'retur', 'opname'] loop
    execute format('select coalesce(jsonb_agg(to_jsonb(t) - ''store_id'' - ''client_id'' order by t.ctid), ''[]''::jsonb) from %I t where t.store_id = $1', tb) into x using sid;
    r := r || jsonb_build_object(tb, x);
  end loop;
  return r;
end $$;

-- Rekap kasir satu hari (untuk tutup kasir)
create or replace function t_rekap(sid uuid, o jsonb, own boolean) returns jsonb language plpgsql stable as $$
declare tg date := t_tgl(o->>'tgl'); m jsonb; c jsonb; rt numeric; bt numeric := null; pt numeric := null; ok boolean := own or t_iz('biaya');
begin
  select coalesce(jsonb_object_agg(metode, jsonb_build_object('n', n, 'total', tot, 'dp', dpt, 'ongkir', ong)), '{}') into m
    from (select metode, count(*) n, sum(total) tot, sum(dp) dpt, sum(ongkir) ong from penjualan where store_id = sid and tgl = tg and status <> 'Batal' group by metode) z;
  select coalesce(jsonb_object_agg(metode, j), '{}') into c from (select metode, sum(jumlah) j from bayar where store_id = sid and tgl = tg and metode <> 'Retur' group by metode) z;
  select coalesce(sum(tunai), 0) into rt from retur where store_id = sid and jenis = 'Jual' and tgl = tg;
  if ok then
    select coalesce(sum(jumlah), 0) into bt from biaya where store_id = sid and tgl = tg and metode = 'Tunai';
    select coalesce((select sum(total) from pembelian where store_id = sid and tgl = tg and status <> 'Batal' and metode = 'Tunai'), 0)
         + coalesce((select sum(jumlah) from bayarh where store_id = sid and tgl = tg and metode = 'Tunai'), 0) into pt;
  end if;
  return jsonb_build_object('tgl', t_ymd(tg), 'metode', m, 'cicil', c, 'returTunai', rt, 'biayaTunai', bt, 'beliTunai', pt);
end $$;
-- =====================================================================
-- FASE 3: SHIFT KASIR DAN PIN KASIR
-- =====================================================================
alter table bayar add column if not exists dibuat timestamptz not null default now();
alter table bayarh add column if not exists dibuat timestamptz not null default now();
alter table biaya add column if not exists dibuat timestamptz not null default now();
alter table retur add column if not exists dibuat timestamptz not null default now();
alter table pembelian add column if not exists dibuat timestamptz not null default now();

create table if not exists shift (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  user_id uuid not null, kasir text not null,
  buka timestamptz not null default now(), modal numeric not null default 0,
  tutup timestamptz, fisik numeric, seharusnya numeric, selisih numeric, tunai_jual numeric,
  catatan text not null default ''
);
create index if not exists shift_s on shift(store_id, buka desc);
create unique index if not exists shift_aktif on shift(store_id, user_id) where tutup is null;
alter table shift enable row level security;

alter table members add column if not exists pin_hash text;
alter table members add column if not exists pin_gagal int not null default 0;
alter table members add column if not exists pin_kunci timestamptz;

create or replace function t_shift_hitung(sid uuid, s shift) returns jsonb language plpgsql stable as $$
declare v_tu numeric; v_dp numeric; v_ci numeric; v_rt numeric; v_bi numeric; v_bl numeric; ak timestamptz := coalesce(s.tutup, now());
begin
  select coalesce(sum(total) filter (where metode = 'Tunai'), 0), coalesce(sum(dp) filter (where metode = 'Kredit'), 0) into v_tu, v_dp
    from penjualan where store_id = sid and petugas = s.kasir and status <> 'Batal' and dibuat >= s.buka and dibuat <= ak;
  select coalesce(sum(jumlah), 0) into v_ci from bayar where store_id = sid and petugas = s.kasir and metode = 'Tunai' and dibuat >= s.buka and dibuat <= ak;
  select coalesce(sum(tunai), 0) into v_rt from retur where store_id = sid and petugas = s.kasir and jenis = 'Jual' and dibuat >= s.buka and dibuat <= ak;
  select coalesce(sum(jumlah), 0) into v_bi from biaya where store_id = sid and petugas = s.kasir and metode = 'Tunai' and dibuat >= s.buka and dibuat <= ak;
  select coalesce((select sum(total) from pembelian where store_id = sid and status <> 'Batal' and metode = 'Tunai' and dibuat >= s.buka and dibuat <= ak and petugas = s.kasir), 0)
       + coalesce((select sum(jumlah) from bayarh where store_id = sid and metode = 'Tunai' and petugas = s.kasir and dibuat >= s.buka and dibuat <= ak), 0) into v_bl;
  return jsonb_build_object('tunai', v_tu, 'dpKredit', v_dp, 'cicilan', v_ci, 'returTunai', v_rt, 'biayaTunai', v_bi, 'beliTunai', v_bl,
    'seharusnya', s.modal + v_tu + v_dp + v_ci - v_rt - v_bi - v_bl);
end $$;

create or replace function t_shift_json(sid uuid, s shift, tz text) returns jsonb language sql stable as $$
  select jsonb_build_object('id', s.id, 'kasir', s.kasir, 'buka', to_char(s.buka at time zone tz, 'YYYY-MM-DD HH24:MI'),
    'tutup', case when s.tutup is null then null else to_char(s.tutup at time zone tz, 'YYYY-MM-DD HH24:MI') end,
    'modal', s.modal, 'fisik', s.fisik, 'seharusnya', s.seharusnya, 'selisih', s.selisih, 'catatan', s.catatan) $$;

create or replace function t_pin_hash(sid uuid, uid uuid, pin text) returns text language sql immutable as $$
  select encode(sha256(convert_to(sid::text || uid::text || pin, 'utf8')), 'hex') $$;

create or replace function t_fase3(sid uuid, act text, p jsonb, uid uuid, m members, own boolean) returns jsonb language plpgsql as $$
declare tz text; s shift; h jsonb; v_fisik numeric; v_modal numeric; v_pin text; tgt uuid; ok boolean; mm members; r jsonb;
begin
  select stores.tz into tz from stores where id = sid;
  if act = 'shift_status' then
    select * into s from shift where store_id = sid and user_id = uid and tutup is null;
    if found then return jsonb_build_object('aktif', t_shift_json(sid, s, tz) || jsonb_build_object('hitung', t_shift_hitung(sid, s)), 'pin', m.pin_hash is not null); end if;
    return jsonb_build_object('aktif', null, 'pin', m.pin_hash is not null);
  elsif act = 'shift_buka' then
    if (p->>'modal') is not null and (p->>'modal') !~ '^\d{1,12}(\.\d+)?$' then raise exception 'Modal awal tidak valid'; end if;
    v_modal := coalesce(nullif(p->>'modal', '')::numeric, 0);
    if exists (select 1 from shift where store_id = sid and user_id = uid and tutup is null) then raise exception 'Shift Anda masih terbuka. Tutup dulu.'; end if;
    insert into shift(store_id, user_id, kasir, modal) values (sid, uid, m.nama, v_modal) returning * into s;
    perform t_audit(sid, 'Buka shift', '#' || s.id, 'Modal awal Rp ' || round(v_modal));
    return jsonb_build_object('aktif', t_shift_json(sid, s, tz) || jsonb_build_object('hitung', t_shift_hitung(sid, s)));
  elsif act = 'shift_tutup' then
    if coalesce(p->>'fisik', '') !~ '^\d{1,12}(\.\d+)?$' then raise exception 'Isi uang tunai di laci'; end if;
    v_fisik := (p->>'fisik')::numeric;
    select * into s from shift where store_id = sid and user_id = uid and tutup is null for update;
    if not found then raise exception 'Tidak ada shift yang terbuka'; end if;
    s.tutup := now(); h := t_shift_hitung(sid, s);
    update shift set tutup = s.tutup, fisik = v_fisik, seharusnya = (h->>'seharusnya')::numeric, selisih = v_fisik - (h->>'seharusnya')::numeric,
      tunai_jual = (h->>'tunai')::numeric, catatan = left(coalesce(p->>'catatan', ''), 200) where id = s.id returning * into s;
    perform t_audit(sid, 'Tutup shift', '#' || s.id, 'Selisih Rp ' || round(s.selisih) || ' (seharusnya ' || round(s.seharusnya) || ', di laci ' || round(s.fisik) || ')');
    return jsonb_build_object('shift', t_shift_json(sid, s, tz), 'hitung', h);
  elsif act = 'shift_daftar' then
    select coalesce(jsonb_agg(t_shift_json(sid, z, tz) order by z.buka desc), '[]') into r from (
      select * from shift where store_id = sid and (own or user_id = uid)
        and buka >= case when (p->>'dari') ~ '^\d{4}-\d{2}-\d{2}$' then ((p->>'dari')::date)::timestamp at time zone tz else '-infinity'::timestamptz end
        and buka < case when (p->>'sampai') ~ '^\d{4}-\d{2}-\d{2}$' then ((p->>'sampai')::date + 1)::timestamp at time zone tz else 'infinity'::timestamptz end
      order by buka desc limit 500) z;
    return jsonb_build_object('shift', r);
  elsif act = 'pin_status' then
    return jsonb_build_object('ada', m.pin_hash is not null);
  elsif act = 'pin_set' then
    tgt := coalesce(nullif(p->>'user_id', '')::uuid, uid);
    if tgt <> uid and not own then raise exception 'Hanya pemilik yang boleh mengatur PIN orang lain'; end if;
    select * into mm from members where store_id = sid and user_id = tgt;
    if not found then raise exception 'Anggota tidak ditemukan'; end if;
    if coalesce((p->>'hapus')::boolean, false) then
      update members set pin_hash = null, pin_gagal = 0, pin_kunci = null where store_id = sid and user_id = tgt;
      perform t_audit(sid, 'Hapus PIN', mm.nama, ''); return jsonb_build_object('ok', true);
    end if;
    v_pin := coalesce(p->>'pin', '');
    if v_pin !~ '^\d{4,6}$' then raise exception 'PIN harus 4 sampai 6 angka'; end if;
    update members set pin_hash = t_pin_hash(sid, tgt, v_pin), pin_gagal = 0, pin_kunci = null where store_id = sid and user_id = tgt;
    perform t_audit(sid, 'Atur PIN', mm.nama, case when tgt = uid then 'oleh diri sendiri' else 'oleh pemilik' end);
    return jsonb_build_object('ok', true, 'salt', sid::text || tgt::text, 'hash', t_pin_hash(sid, tgt, v_pin));
  elsif act = 'pin_cek' then
    if m.pin_hash is null then return jsonb_build_object('ok', true, 'kosong', true); end if;
    if m.pin_kunci is not null and m.pin_kunci > now() then
      return jsonb_build_object('ok', false, 'kunci', ceil(extract(epoch from m.pin_kunci - now()))::int);
    end if;
    v_pin := coalesce(p->>'pin', '');
    if t_pin_hash(sid, uid, v_pin) = m.pin_hash then
      update members set pin_gagal = 0, pin_kunci = null where store_id = sid and user_id = uid;
      return jsonb_build_object('ok', true, 'salt', sid::text || uid::text, 'hash', m.pin_hash);
    end if;
    update members set pin_kunci = case when pin_gagal + 1 >= 5 then now() + interval '5 minutes' else null end,
      pin_gagal = case when pin_gagal + 1 >= 5 then 0 else pin_gagal + 1 end where store_id = sid and user_id = uid;
    return jsonb_build_object('ok', false, 'sisa', greatest(0, 5 - (m.pin_gagal + 1)));
  end if;
  raise exception 'Aksi tidak dikenal: %', act;
end $$;
-- =====================================================================
-- FASE 4: DOKUMEN GROSIR (penawaran, PO) DAN BATAS KREDIT PELANGGAN
-- =====================================================================
create table if not exists dokumen (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  jenis text not null check (jenis in ('PN', 'PO')),
  no text not null, tgl date not null, pihak text not null default '',
  items jsonb not null default '[]', meta jsonb not null default '{}',
  total numeric not null default 0, catatan text not null default '', berlaku date,
  status text not null default 'Draft' check (status in ('Draft', 'Terkirim', 'Disetujui', 'Ditolak', 'Selesai', 'Batal')),
  petugas text not null default '', dibuat timestamptz not null default now(),
  unique (store_id, no)
);
create index if not exists dokumen_s on dokumen(store_id, jenis, id desc);
alter table dokumen enable row level security;

create or replace function t_piutang_pel(sid uuid, nm text) returns numeric language sql stable as $$
  select coalesce((select sum(total - dp) from penjualan where store_id = sid and status <> 'Batal' and lower(pelanggan) = lower(nm)), 0)
       - coalesce((select sum(b.jumlah) from bayar b join penjualan p on p.store_id = b.store_id and p.no = b.no
                   where b.store_id = sid and p.status <> 'Batal' and lower(p.pelanggan) = lower(nm)), 0) $$;

create or replace function t_dok_json(d dokumen) returns jsonb language sql stable as $$
  select jsonb_build_object('no', d.no, 'jenis', d.jenis, 'tgl', t_ymd(d.tgl), 'pihak', d.pihak, 'items', d.items, 'meta', d.meta,
    'total', d.total, 'catatan', d.catatan, 'berlaku', case when d.berlaku is null then '' else t_ymd(d.berlaku) end, 'status', d.status, 'petugas', d.petugas) $$;

create or replace function t_fase4(sid uuid, act text, p jsonb, own boolean) returns jsonb language plpgsql as $$
declare d dokumen; jn text; pref text; seq int; nomor text; tg date; it jsonb; n int; tt numeric; pt text := coalesce(nullif(current_setting('tipo.pt', true), ''), '');
begin
  if act = 'dok_daftar' then
    return jsonb_build_object('dok', coalesce((select jsonb_agg(t_dok_json(z) order by z.id desc) from (
      select * from dokumen where store_id = sid and (coalesce(p->>'jenis', '') = '' or jenis = p->>'jenis') order by id desc limit 300) z), '[]'));
  elsif act = 'dok_simpan' then
    jn := case p->>'jenis' when 'PN' then 'PN' when 'PO' then 'PO' else null end;
    if jn is null then raise exception 'Jenis dokumen tidak valid'; end if;
    it := coalesce(p->'items', '[]');
    if jsonb_typeof(it) <> 'array' then raise exception 'Daftar barang tidak valid'; end if;
    n := jsonb_array_length(it);
    if n = 0 then raise exception 'Isi barang dulu sebelum menyimpan dokumen'; end if;
    if n > 60 then raise exception 'Maksimal 60 barang per dokumen'; end if;
    if length(it::text) > 60000 then raise exception 'Dokumen terlalu besar'; end if;
    tg := t_tgl(p->>'tgl');
    tt := greatest(0, round(coalesce(t_num(p->>'total'), 0)));
    pref := jn || '-' || to_char(tg, 'YYMM') || '-';
    select coalesce(max(substr(no, length(pref) + 1)::int), 0) + 1 into seq from dokumen where store_id = sid and no like pref || '%' and substr(no, length(pref) + 1) ~ '^\d+$';
    nomor := pref || lpad(seq::text, 3, '0');
    insert into dokumen(store_id, jenis, no, tgl, pihak, items, meta, total, catatan, berlaku, petugas)
    values (sid, jn, nomor, tg, left(btrim(coalesce(p->>'pihak', '')), 80), it, case when jsonb_typeof(p->'meta') = 'object' then p->'meta' else '{}'::jsonb end, tt,
      left(coalesce(p->>'catatan', ''), 300), case when (p->>'berlaku') ~ '^\d{4}-\d{2}-\d{2}$' then (p->>'berlaku')::date else null end, pt)
    returning * into d;
    perform t_audit(sid, case jn when 'PN' then 'Buat penawaran' else 'Buat PO' end, nomor, 'Rp ' || round(tt));
    return jsonb_build_object('dok', t_dok_json(d));
  elsif act = 'dok_status' then
    if coalesce(p->>'status', '') not in ('Draft', 'Terkirim', 'Disetujui', 'Ditolak', 'Selesai', 'Batal') then raise exception 'Status tidak valid'; end if;
    update dokumen set status = p->>'status' where store_id = sid and no = p->>'no' returning * into d;
    if not found then raise exception 'Dokumen tidak ditemukan'; end if;
    return jsonb_build_object('dok', t_dok_json(d));
  elsif act = 'dok_hapus' then
    select * into d from dokumen where store_id = sid and no = p->>'no';
    if not found then raise exception 'Dokumen tidak ditemukan'; end if;
    if not own and d.status <> 'Draft' then raise exception 'Hanya pemilik yang boleh menghapus dokumen yang sudah diproses'; end if;
    delete from dokumen where id = d.id;
    perform t_audit(sid, 'Hapus dokumen', d.no, d.pihak);
    return jsonb_build_object('ok', true);
  end if;
  raise exception 'Aksi tidak dikenal: %', act;
end $$;

-- =====================================================================
-- BATCH, AKUN, TOKO, ANGGOTA, DAN PINTU MASUK (satu-satunya yang boleh dipanggil aplikasi)
-- =====================================================================
create or replace function t_batch(sid uuid, ops jsonb, pt text, own boolean) returns jsonb language plpgsql as $$
declare op jsonb; res jsonb := '[]'; r jsonb; typ text; cid text; p jsonb; tbl text; dup boolean; nomor text;
begin
  for op in select * from jsonb_array_elements(coalesce(ops, '[]')) loop
    cid := nullif(op->>'id', ''); typ := op->>'type'; p := coalesce(op->'p', '{}'); r := jsonb_build_object('id', cid);
    begin
      tbl := case typ when 'masuk' then 'masuk' when 'keluar' then 'keluar' when 'opname' then 'opname' when 'jual' then 'penjualan' when 'bayar' then 'bayar'
                      when 'beli' then 'pembelian' when 'bayarh' then 'bayarh' when 'biaya' then 'biaya' when 'retur' then 'retur' else null end;
      if tbl is null then raise exception 'Jenis transaksi tidak dikenal'; end if;
      dup := false;
      if cid is not null then execute format('select exists (select 1 from %I where store_id = $1 and client_id = $2)', tbl) into dup using sid, cid; end if;
      if dup then
        r := r || jsonb_build_object('ok', true, 'dup', true);
      else
        nomor := null;
        if typ = 'masuk' then perform t_masuk(sid, p, pt, cid);
        elsif typ = 'keluar' then perform t_keluar(sid, p, pt, cid);
        elsif typ = 'opname' then perform t_opname(sid, p, pt, cid);
        elsif typ = 'jual' then nomor := t_jual(sid, p, pt, cid);
        elsif typ = 'bayar' then perform t_bayar(sid, p, pt, cid);
        elsif typ = 'beli' then nomor := t_beli(sid, p, pt, cid);
        elsif typ = 'bayarh' then perform t_bayarh(sid, p, pt, cid, own);
        elsif typ = 'biaya' then perform t_biaya(sid, p, pt, cid, own);
        elsif typ = 'retur' then nomor := t_retur(sid, p, pt, cid, own);
        end if;
        r := r || jsonb_build_object('ok', true);
        if nomor is not null then r := r || jsonb_build_object('no', nomor); end if;
      end if;
    exception when others then
      r := jsonb_build_object('id', cid, 'ok', false, 'error', sqlerrm);
    end;
    res := res || r;
  end loop;
  return jsonb_build_object('results', res, 'data', t_getdata(sid, pt, own));
end $$;

create or replace function t_anggota(sid uuid) returns jsonb language sql stable as $$
  select jsonb_build_object(
    'anggota', coalesce((select jsonb_agg(jsonb_build_object('user_id', user_id, 'nama', nama, 'email', email, 'role', role, 'aktif', aktif, 'izin', izin) order by dibuat) from members where store_id = sid), '[]'),
    'undangan', coalesce((select jsonb_agg(jsonb_build_object('code', code, 'role', role, 'nama', nama, 'kedaluwarsa', kedaluwarsa) order by kedaluwarsa)
                          from invites where store_id = sid and dipakai_oleh is null and kedaluwarsa > now()), '[]'),
    'undanganEmail', coalesce((select jsonb_agg(jsonb_build_object('email', email, 'role', role, 'nama', nama) order by dibuat) from invite_email where store_id = sid), '[]')) $$;

-- ---- akun: dipanggil tanpa toko ----
create or replace function tipo_toko_saya() returns jsonb language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); em text;
begin
  if uid is null then raise exception 'AUTH' using errcode = '28000'; end if;
  -- klaim undangan email: email akun ini sudah didaftarkan pemilik sebagai staf
  select lower(btrim(coalesce(email, ''))) into em from auth.users where id = uid;
  if em <> '' and exists (select 1 from invite_email where email = em) then
    insert into members(store_id, user_id, role, nama, email)
    select i.store_id, uid, i.role, left(coalesce(nullif(btrim(i.nama), ''), nullif(split_part(em, '@', 1), ''), 'Petugas'), 60), em from invite_email i where i.email = em
    on conflict (store_id, user_id) do update set role = excluded.role, aktif = true;
    delete from invite_email where email = em;
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'nama', s.nama, 'role', m.role, 'petugas', m.nama) order by s.dibuat)
                   from members m join stores s on s.id = m.store_id where m.user_id = auth.uid() and m.aktif), '[]'::jsonb);
end $$;

create or replace function tipo_buat_toko(p_nama text, p_pemilik text default '', p_tz text default 'Asia/Jakarta') returns jsonb language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); sid uuid; em text; nm text;
begin
  if uid is null then raise exception 'AUTH' using errcode = '28000'; end if;
  if btrim(coalesce(p_nama, '')) = '' then raise exception 'Nama toko wajib diisi'; end if;
  if (select count(*) from members where user_id = uid and role = 'owner') >= 20 then raise exception 'Batas jumlah toko per akun tercapai'; end if;
  if not exists (select 1 from pg_timezone_names where name = coalesce(p_tz, '')) then raise exception 'Zona waktu tidak valid'; end if;
  select coalesce(email, '') into em from auth.users where id = uid;
  nm := coalesce(nullif(btrim(p_pemilik), ''), nullif(split_part(em, '@', 1), ''), 'Pemilik');
  insert into stores(nama, tz) values (left(btrim(p_nama), 80), p_tz) returning id into sid;
  insert into members(store_id, user_id, role, nama, email) values (sid, uid, 'owner', left(nm, 60), em);
  return jsonb_build_object('id', sid, 'nama', left(btrim(p_nama), 80), 'role', 'owner', 'petugas', left(nm, 60));
end $$;

create or replace function tipo_gabung(p_kode text, p_nama text default '') returns jsonb language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); iv invites; em text; nm text; sx stores;
begin
  if uid is null then raise exception 'AUTH' using errcode = '28000'; end if;
  select * into iv from invites where code = upper(btrim(coalesce(p_kode, ''))) for update;
  if not found or iv.dipakai_oleh is not null or iv.kedaluwarsa < now() then raise exception 'Kode undangan tidak valid atau sudah kedaluwarsa'; end if;
  select coalesce(email, '') into em from auth.users where id = uid;
  nm := coalesce(nullif(btrim(p_nama), ''), nullif(iv.nama, ''), nullif(split_part(em, '@', 1), ''), 'Petugas');
  insert into members(store_id, user_id, role, nama, email) values (iv.store_id, uid, iv.role, left(nm, 60), em)
  on conflict (store_id, user_id) do update set role = excluded.role, nama = excluded.nama, aktif = true;
  update invites set dipakai_oleh = uid, dipakai_pada = now() where code = iv.code;
  select * into sx from stores where id = iv.store_id;
  return jsonb_build_object('id', sx.id, 'nama', sx.nama, 'role', iv.role, 'petugas', left(nm, 60));
end $$;


-- v31 tahap 2: catatan aktivitas (audit) dan impor barang
create table if not exists audit (
  id bigint generated always as identity primary key,
  store_id uuid not null references stores(id) on delete cascade,
  waktu timestamptz not null default now(), petugas text not null default '', aksi text not null, ref text not null default '', detail text not null default ''
);
create index if not exists audit_s on audit(store_id, waktu desc);
alter table audit enable row level security;

create or replace function t_audit(sid uuid, aksi text, ref text, detail text) returns void language plpgsql as $$
begin
  insert into audit(store_id, petugas, aksi, ref, detail)
  values (sid, left(coalesce(nullif(current_setting('tipo.pt', true), ''), ''), 60), left(aksi, 40), left(coalesce(ref, ''), 60), left(coalesce(detail, ''), 400));
end $$;

create or replace function t_audit_baca(sid uuid, o jsonb, own boolean) returns jsonb language plpgsql stable as $$
declare tz text; dari timestamptz; sampai timestamptz; r jsonb;
begin
  if not own then raise exception 'Catatan aktivitas hanya untuk pemilik'; end if;
  select stores.tz into tz from stores where id = sid;
  dari := case when (o->>'dari') ~ '^\d{4}-\d{2}-\d{2}$' then ((o->>'dari')::date)::timestamp at time zone tz else '-infinity'::timestamptz end;
  sampai := case when (o->>'sampai') ~ '^\d{4}-\d{2}-\d{2}$' then ((o->>'sampai')::date + 1)::timestamp at time zone tz else 'infinity'::timestamptz end;
  select coalesce(jsonb_agg(jsonb_build_object('waktu', to_char(waktu at time zone tz, 'YYYY-MM-DD HH24:MI'), 'petugas', petugas, 'aksi', aksi, 'ref', ref, 'detail', detail) order by waktu desc, id desc), '[]') into r
    from (select * from audit where store_id = sid and waktu >= dari and waktu < sampai order by waktu desc, id desc limit 1000) z;
  return jsonb_build_object('log', r);
end $$;

create or replace function t_impor_barang(sid uuid, o jsonb, own boolean) returns jsonb language plpgsql as $$
declare it jsonb; n int := jsonb_array_length(coalesce(o->'items', '[]')); baru int := 0; ubah int := 0; gagal jsonb := '[]'; ada boolean; i int := 0;
begin
  if not own then raise exception 'Impor barang hanya untuk pemilik'; end if;
  if n = 0 then raise exception 'Tidak ada barang untuk diimpor'; end if;
  if n > 300 then raise exception 'Maksimal 300 barang per kiriman'; end if;
  for it in select * from jsonb_array_elements(o->'items') loop
    i := i + 1;
    begin
      select exists (select 1 from barang where store_id = sid and upper(btrim(kode)) = upper(btrim(coalesce(it->>'kode', '')))) into ada;
      perform t_simpan_barang(sid, it || jsonb_build_object('ubah', ada));
      if ada then ubah := ubah + 1; else baru := baru + 1; end if;
    exception when others then
      gagal := gagal || jsonb_build_object('baris', coalesce((it->>'baris')::int, i), 'kode', coalesce(it->>'kode', ''), 'error', sqlerrm);
    end;
  end loop;
  perform t_audit(sid, 'Impor barang', '', baru || ' baru, ' || ubah || ' diperbarui, ' || jsonb_array_length(gagal) || ' gagal');
  return jsonb_build_object('baru', baru, 'ubah', ubah, 'gagal', gagal);
end $$;

-- ---- pintu masuk utama ----
create or replace function tipo_api(sid uuid, act text, p jsonb default '{}') returns jsonb language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid(); m members; own boolean; pt text; r jsonb; kode text; ak int;
begin
  if uid is null then raise exception 'AUTH' using errcode = '28000'; end if;
  select * into m from members where store_id = sid and user_id = uid and aktif;
  if not found then raise exception 'AKSES_DITOLAK' using errcode = '28000'; end if;
  own := m.role = 'owner'; pt := m.nama; p := coalesce(p, '{}');
  perform set_config('tipo.izin', case when own then '{"harga":true,"batal":true,"biaya":true,"laporan":true,"kredit":true}' else coalesce(m.izin, '{}')::text end, true);
  perform set_config('tipo.pt', pt, true);
  if act in ('batal', 'batalbeli', 'hapus', 'hapusbiaya', 'toko', 'anggota_ubah', 'undang', 'undang_email', 'batal_undang_email', 'batalundang') then
    perform t_audit(sid, case act when 'batal' then 'Batalkan nota penjualan' when 'batalbeli' then 'Batalkan nota pembelian' when 'hapus' then 'Hapus data' when 'hapusbiaya' then 'Hapus biaya'
      when 'toko' then 'Ubah data toko' when 'anggota_ubah' then 'Ubah anggota/izin' else 'Undang atau batalkan undangan' end,
      coalesce(p->>'no', p->>'row', p->>'email', ''), case act when 'toko' then coalesce(p->>'nama', '') when 'hapus' then 'Tabel ' || coalesce(p->>'sheet', '') || ' baris ' || coalesce(p->>'row', '') when 'hapusbiaya' then '' when 'batal' then '' when 'batalbeli' then '' else left(coalesce(p::text, ''), 300) end);
  end if;
  if act not in ('ping', 'getData', 'laporan', 'detailnota', 'anggota', 'cadangan', 'rekap', 'audit') then perform pg_advisory_xact_lock(hashtextextended(sid::text, 0)); end if;

  if act = 'ping' then return jsonb_build_object('nama', pt, 'owner', own);
  elsif act = 'getData' then return t_getdata(sid, pt, own);
  elsif act = 'batch' then return t_batch(sid, p->'ops', pt, own);
  elsif act = 'detailnota' then return t_detail(sid, p, own);
  elsif act = 'laporan' then return t_laporan(sid, p, own);
  elsif act = 'barang' then perform t_simpan_barang(sid, p);
  elsif act = 'hapus' then perform t_hapus(sid, p);
  elsif act = 'pelanggan' then perform t_simpan_pelanggan(sid, p, own);
  elsif act = 'supplier' then perform t_simpan_supplier(sid, p, own);
  elsif act = 'batal' then perform t_batal(sid, p, own);
  elsif act = 'batalbeli' then perform t_batalbeli(sid, p, own);
  elsif act = 'hapusbiaya' then perform t_hapusbiaya(sid, p, own);
  elsif act = 'toko' then perform t_simpan_toko(sid, p, own);
  elsif act = 'barcode' then perform t_simpan_barcode(sid, p);
  elsif act = 'antar' then perform t_antar(sid, p);
  elsif act = 'cadangan' then return t_cadangan(sid, own);
  elsif act = 'audit' then return t_audit_baca(sid, p, own);
  elsif act = 'impor_barang' then return t_impor_barang(sid, p, own);
  elsif act = 'rekap' then return t_rekap(sid, p, own);
  elsif act like 'shift\_%' or act like 'pin\_%' then return t_fase3(sid, act, p, uid, m, own);
  elsif act like 'dok\_%' then return t_fase4(sid, act, p, own);
  elsif act = 'anggota' then
    if not own then raise exception 'Hanya pemilik yang boleh mengelola anggota'; end if;
    return t_anggota(sid);
  elsif act = 'undang' then
    if not own then raise exception 'Hanya pemilik yang boleh mengundang anggota'; end if;
    if coalesce(p->>'role', 'staff') not in ('owner', 'staff') then raise exception 'Peran tidak valid'; end if;
    kode := upper(substr(md5(random()::text || clock_timestamp()::text || uid::text), 1, 8));
    kode := substr(kode, 1, 4) || '-' || substr(kode, 5, 4);
    insert into invites(code, store_id, role, nama, dibuat_oleh) values (kode, sid, coalesce(p->>'role', 'staff'), left(btrim(coalesce(p->>'nama', '')), 60), uid);
    return t_anggota(sid) || jsonb_build_object('kode', kode);
  elsif act = 'undang_email' then
    if not own then raise exception 'Hanya pemilik yang boleh mengundang anggota'; end if;
    kode := lower(btrim(coalesce(p->>'email', '')));
    if kode !~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$' or length(kode) > 120 then raise exception 'Email tidak valid'; end if;
    if coalesce(p->>'role', 'staff') not in ('owner', 'staff') then raise exception 'Peran tidak valid'; end if;
    if exists (select 1 from members where store_id = sid and lower(email) = kode and aktif) then raise exception 'Email ini sudah menjadi anggota toko'; end if;
    if (select count(*) from invite_email where store_id = sid) >= 30 then raise exception 'Terlalu banyak undangan yang belum dipakai'; end if;
    insert into invite_email(store_id, email, role, nama, dibuat_oleh) values (sid, kode, coalesce(p->>'role', 'staff'), left(btrim(coalesce(p->>'nama', '')), 60), uid)
    on conflict (store_id, email) do update set role = excluded.role, nama = excluded.nama, dibuat = now();
    return t_anggota(sid);
  elsif act = 'batal_undang_email' then
    if not own then raise exception 'Hanya pemilik yang boleh mengelola anggota'; end if;
    delete from invite_email where store_id = sid and email = lower(btrim(coalesce(p->>'email', '')));
    return t_anggota(sid);
  elsif act = 'batalundang' then
    if not own then raise exception 'Hanya pemilik yang boleh mengelola anggota'; end if;
    delete from invites where store_id = sid and code = upper(btrim(coalesce(p->>'code', '')));
    return t_anggota(sid);
  elsif act = 'anggota_ubah' then
    if not own then raise exception 'Hanya pemilik yang boleh mengelola anggota'; end if;
    if p->>'user_id' is null then raise exception 'Anggota tidak valid'; end if;
    if p ? 'role' and p->>'role' not in ('owner', 'staff') then raise exception 'Peran tidak valid'; end if;
    update members set role = coalesce(p->>'role', role), aktif = coalesce((p->>'aktif')::boolean, aktif),
      izin = case when p ? 'izin' then jsonb_build_object('harga', coalesce((p->'izin'->>'harga')::boolean, false), 'batal', coalesce((p->'izin'->>'batal')::boolean, false), 'biaya', coalesce((p->'izin'->>'biaya')::boolean, false), 'laporan', coalesce((p->'izin'->>'laporan')::boolean, false), 'kredit', coalesce((p->'izin'->>'kredit')::boolean, false)) else izin end
      where store_id = sid and user_id = (p->>'user_id')::uuid;
    select count(*) into ak from members where store_id = sid and role = 'owner' and aktif;
    if ak = 0 then raise exception 'Toko harus punya minimal satu pemilik aktif'; end if;
    return t_anggota(sid);
  else raise exception 'Aksi tidak dikenal';
  end if;
  return t_getdata(sid, pt, own);
end $$;

-- =====================================================================
-- HAK AKSES: hanya pengguna yang sudah masuk yang boleh memanggil 4 fungsi ini
-- =====================================================================
revoke all on all tables in schema public from anon, authenticated;
revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function tipo_api(uuid, text, jsonb) to authenticated;
grant execute on function tipo_toko_saya() to authenticated;
grant execute on function tipo_buat_toko(text, text, text) to authenticated;
grant execute on function tipo_gabung(text, text) to authenticated;
