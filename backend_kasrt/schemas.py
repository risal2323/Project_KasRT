from pydantic import BaseModel, EmailStr, Field
from typing import Optional, List, Literal
from datetime import date, datetime


# ==========================================
# AUTH SCHEMAS
# ==========================================
class LoginRequest(BaseModel):
    email: str
    password: str


class LoginResponse(BaseModel):
    id_user: int
    nama_kk: str
    no_rumah: str
    role: str
    email: str
    no_hp: Optional[str] = None
    status_huni: Optional[str] = None

    class Config:
        from_attributes = True


# ==========================================
# USER SCHEMAS
# ==========================================
class UserBase(BaseModel):
    nama_kk: str
    no_rumah: str
    no_hp: Optional[str] = None
    email: str
    role: Literal['bendahara', 'warga'] = 'warga'
    status_huni: Optional[str] = 'Tetap'


class UserCreate(UserBase):
    password: str


class UserUpdate(BaseModel):
    nama_kk: Optional[str] = None
    no_rumah: Optional[str] = None
    no_hp: Optional[str] = None
    email: Optional[str] = None
    password: Optional[str] = None
    role: Optional[Literal['bendahara', 'warga']] = None
    status_huni: Optional[str] = None


class UserResponse(UserBase):
    id_user: int

    class Config:
        from_attributes = True


# ==========================================
# KATEGORI IURAN SCHEMAS
# ==========================================
class KategoriBase(BaseModel):
    nama_iuran: str
    jenis: Literal['wajib_bulanan', 'insidental']
    nominal: int
    is_active: Optional[bool] = True


class KategoriCreate(KategoriBase):
    pass


class KategoriUpdate(BaseModel):
    nama_iuran: Optional[str] = None
    jenis: Optional[Literal['wajib_bulanan', 'insidental']] = None
    nominal: Optional[int] = None
    is_active: Optional[bool] = None


class KategoriResponse(KategoriBase):
    id_kategori: int

    class Config:
        from_attributes = True


# ==========================================
# METODE PEMBAYARAN SCHEMAS
# ==========================================
class MetodeBase(BaseModel):
    nama_bank_ewallet: str
    nomor_rekening: str
    atas_nama: str
    qris_image_url: Optional[str] = None


class MetodeCreate(BaseModel):
    nama_bank_ewallet: str
    nomor_rekening: str
    atas_nama: str


class MetodeUpdate(BaseModel):
    nama_bank_ewallet: Optional[str] = None
    nomor_rekening: Optional[str] = None
    atas_nama: Optional[str] = None
    qris_image_url: Optional[str] = None


class MetodeResponse(MetodeBase):
    id_metode: int

    class Config:
        from_attributes = True


# ==========================================
# KAS MASUK SCHEMAS
# ==========================================
class VerifikasiKasMasuk(BaseModel):
    status: Literal['lunas', 'ditolak']
    catatan: Optional[str] = None


class KasMasukResponse(BaseModel):
    id_kas_masuk: int
    user_id: int
    kategori_id: int
    metode_id: int
    bulan_tahun: str
    nominal: int
    bukti_transfer_url: str
    status: Literal['pending', 'lunas', 'ditolak']
    catatan: Optional[str] = None
    created_at: Optional[datetime] = None

    # Joined information
    user_nama_kk: Optional[str] = None
    user_no_rumah: Optional[str] = None
    user_no_hp: Optional[str] = None
    kategori_nama_iuran: Optional[str] = None
    kategori_jenis: Optional[str] = None
    metode_nama_bank: Optional[str] = None
    metode_nomor_rekening: Optional[str] = None
    metode_atas_nama: Optional[str] = None

    class Config:
        from_attributes = True


# ==========================================
# KAS KELUAR SCHEMAS
# ==========================================
class KasKeluarCreate(BaseModel):
    keperluan: str
    nominal: int
    tanggal: date
    keterangan: Optional[str] = None
    user_id: Optional[int] = None


class KasKeluarUpdate(BaseModel):
    keperluan: Optional[str] = None
    nominal: Optional[int] = None
    tanggal: Optional[date] = None
    keterangan: Optional[str] = None
    user_id: Optional[int] = None


class KasKeluarResponse(BaseModel):
    id_kas_keluar: int
    user_id: Optional[int] = None
    keperluan: str
    nominal: int
    tanggal: date
    keterangan: Optional[str] = None
    bukti_nota_url: Optional[str] = None
    nama_bendahara: Optional[str] = None

    class Config:
        from_attributes = True


# ==========================================
# DASHBOARD SUMMARY SCHEMAS
# ==========================================
class RekapitulasiBulanan(BaseModel):
    bulan: str
    pemasukan: int
    pengeluaran: int


class DashboardSummary(BaseModel):
    total_pemasukan: int
    total_pengeluaran: int
    saldo_akhir: int
    total_warga: int
    transaksi_pending: int
    transaksi_lunas: int
    transaksi_ditolak: int
    rekapitulasi_bulanan: List[RekapitulasiBulanan]

