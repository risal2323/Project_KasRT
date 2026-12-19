from sqlalchemy import Column, Integer, String, Text, Date, DateTime, Boolean, ForeignKey, Enum as SQLEnum, func
from sqlalchemy.orm import relationship
from database import Base
import enum


class RoleEnum(str, enum.Enum):
    bendahara = "bendahara"
    warga = "warga"


class JenisIuranEnum(str, enum.Enum):
    wajib_bulanan = "wajib_bulanan"
    insidental = "insidental"


class StatusKasMasukEnum(str, enum.Enum):
    pending = "pending"
    lunas = "lunas"
    ditolak = "ditolak"


class User(Base):
    __tablename__ = "users"

    id_user = Column(Integer, primary_key=True, autoincrement=True, index=True)
    nama_kk = Column(String(100), nullable=False)
    no_rumah = Column(String(20), nullable=False)
    no_hp = Column(String(20), nullable=True)
    email = Column(String(100), nullable=False, unique=True, index=True)
    password = Column(String(255), nullable=False)
    role = Column(SQLEnum('bendahara', 'warga', name='role_enum'), nullable=False, default='warga')
    status_huni = Column(String(30), nullable=True, default='Tetap')

    kas_masuk = relationship("KasMasuk", back_populates="user", cascade="all, delete")
    kas_keluar = relationship("KasKeluar", back_populates="user")


class KategoriIuran(Base):
    __tablename__ = "kategori_iuran"

    id_kategori = Column(Integer, primary_key=True, autoincrement=True, index=True)
    nama_iuran = Column(String(100), nullable=False)
    jenis = Column(SQLEnum('wajib_bulanan', 'insidental', name='jenis_iuran_enum'), nullable=False)
    nominal = Column(Integer, nullable=False)
    is_active = Column(Boolean, default=True)

    kas_masuk = relationship("KasMasuk", back_populates="kategori", cascade="all, delete")


class MetodePembayaran(Base):
    __tablename__ = "metode_pembayaran"

    id_metode = Column(Integer, primary_key=True, autoincrement=True, index=True)
    nama_bank_ewallet = Column(String(50), nullable=False)
    nomor_rekening = Column(String(50), nullable=False)
    atas_nama = Column(String(100), nullable=False)
    qris_image_url = Column(String(255), nullable=True)

    kas_masuk = relationship("KasMasuk", back_populates="metode", cascade="all, delete")


class KasMasuk(Base):
    __tablename__ = "kas_masuk"

    id_kas_masuk = Column(Integer, primary_key=True, autoincrement=True, index=True)
    id_user = Column(Integer, ForeignKey("users.id_user", ondelete="CASCADE"), nullable=False)
    id_kategori = Column(Integer, ForeignKey("kategori_iuran.id_kategori", ondelete="CASCADE"), nullable=False)
    id_metode = Column(Integer, ForeignKey("metode_pembayaran.id_metode", ondelete="CASCADE"), nullable=False)
    bulan_tahun = Column(String(30), nullable=False)
    nominal = Column(Integer, nullable=False)
    bukti_transfer_url = Column(String(255), nullable=False)
    status = Column(SQLEnum('pending', 'lunas', 'ditolak', name='status_kas_masuk_enum'), default='pending')
    catatan = Column(Text, nullable=True)
    created_at = Column(DateTime, server_default=func.now())

    user = relationship("User", back_populates="kas_masuk")
    kategori = relationship("KategoriIuran", back_populates="kas_masuk")
    metode = relationship("MetodePembayaran", back_populates="kas_masuk")


class KasKeluar(Base):
    __tablename__ = "kas_keluar"

    id_kas_keluar = Column(Integer, primary_key=True, autoincrement=True, index=True)
    id_user = Column(Integer, ForeignKey("users.id_user", ondelete="SET NULL"), nullable=True)
    keperluan = Column(String(150), nullable=False)
    nominal = Column(Integer, nullable=False)
    tanggal = Column(Date, nullable=False)
    keterangan = Column(Text, nullable=True)
    bukti_nota_url = Column(String(255), nullable=True)

    user = relationship("User", back_populates="kas_keluar")

