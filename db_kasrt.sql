-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Dec 18, 2026 at 11:41 AM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `db_kasrt`
--

-- --------------------------------------------------------

--
-- Table structure for table `kas_keluar`
--

CREATE TABLE `kas_keluar` (
  `id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `keperluan` varchar(150) NOT NULL,
  `nominal` int(11) NOT NULL,
  `tanggal` date NOT NULL,
  `keterangan` text DEFAULT NULL,
  `bukti_nota_url` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `kas_keluar`
--

INSERT INTO `kas_keluar` (`id`, `user_id`, `keperluan`, `nominal`, `tanggal`, `keterangan`, `bukti_nota_url`) VALUES
(2, 1, 'pembelian lampu pos', 20000, '2026-11-18', NULL, '/uploads/nota/nota_5cebc2b343.webp'),
(3, 1, 'arisan', 80000, '2026-12-08', 'membeli ikan', '/uploads/nota/nota_5825e336ed.webp');

-- --------------------------------------------------------

--
-- Table structure for table `kas_masuk`
--

CREATE TABLE `kas_masuk` (
  `id` int(11) NOT NULL,
  `user_id` int(11) NOT NULL,
  `kategori_id` int(11) NOT NULL,
  `metode_id` int(11) NOT NULL,
  `bulan_tahun` varchar(30) NOT NULL,
  `nominal` int(11) NOT NULL,
  `bukti_transfer_url` varchar(255) NOT NULL,
  `status` enum('pending','lunas','ditolak') DEFAULT 'pending',
  `catatan` text DEFAULT NULL,
  `created_at` datetime DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `kas_masuk`
--

INSERT INTO `kas_masuk` (`id`, `user_id`, `kategori_id`, `metode_id`, `bulan_tahun`, `nominal`, `bukti_transfer_url`, `status`, `catatan`, `created_at`) VALUES
(2, 2, 1, 1, 'November 2026', 50000, '/uploads/bukti_transfer/transfer_ebe954759d.webp', 'ditolak', 'maaf karena anda membayar 2 kali', '2026-11-18 03:15:49'),
(3, 2, 1, 1, 'November 2026', 50000, '/uploads/bukti_transfer/transfer_c29af30642.webp', 'lunas', 'Pembayaran disetujui & diverifikasi oleh bendahara.', '2026-11-18 03:16:15'),
(4, 3, 1, 1, 'November 2026', 50000, '/uploads/bukti_transfer/transfer_eb0c06f144.jpg', 'lunas', 'Pembayaran disetujui & diverifikasi oleh bendahara.', '2026-11-20 00:42:20'),
(5, 4, 1, 1, 'November 2026', 50000, '/uploads/bukti_transfer/transfer_cc9a43f2bb.webp', 'lunas', 'Pembayaran disetujui & diverifikasi oleh bendahara.', '2026-11-25 13:39:32'),
(6, 5, 1, 1, 'Desember 2026', 50000, '/uploads/bukti_transfer/transfer_1b5cd354c3.webp', 'lunas', 'Pembayaran disetujui & diverifikasi oleh bendahara.', '2026-12-06 23:57:17'),
(7, 6, 1, 1, 'Desember 2026', 50000, '/uploads/bukti_transfer/transfer_2a737fc114.jpg', 'lunas', 'Pembayaran disetujui & diverifikasi oleh bendahara.', '2026-12-08 11:43:12'),
(8, 2, 1, 1, 'Desember 2026', 50000, '/uploads/bukti_transfer/transfer_1e4b62dc28.png', 'ditolak', 'transefer tidak masuk', '2026-12-08 11:46:46');

-- --------------------------------------------------------

--
-- Table structure for table `kategori_iuran`
--

CREATE TABLE `kategori_iuran` (
  `id` int(11) NOT NULL,
  `nama_iuran` varchar(100) NOT NULL,
  `jenis` enum('wajib_bulanan','insidental') NOT NULL,
  `nominal` int(11) NOT NULL,
  `is_active` tinyint(1) DEFAULT 1
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `kategori_iuran`
--

INSERT INTO `kategori_iuran` (`id`, `nama_iuran`, `jenis`, `nominal`, `is_active`) VALUES
(1, 'Iuran Wajib Bulanan', 'wajib_bulanan', 50000, 1),
(2, 'Renovasi Pos Ronda & Gapura', 'insidental', 25000, 0);

-- --------------------------------------------------------

--
-- Table structure for table `metode_pembayaran`
--

CREATE TABLE `metode_pembayaran` (
  `id` int(11) NOT NULL,
  `nama_bank_ewallet` varchar(50) NOT NULL,
  `nomor_rekening` varchar(50) NOT NULL,
  `atas_nama` varchar(100) NOT NULL,
  `qris_image_url` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `metode_pembayaran`
--

INSERT INTO `metode_pembayaran` (`id`, `nama_bank_ewallet`, `nomor_rekening`, `atas_nama`, `qris_image_url`) VALUES
(1, 'Bank BCA', '8271-0092-3408', 'Kas RT 04 Budiarto', '/uploads/qris/qris_81c0a6f7c4.jpg');

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` int(11) NOT NULL,
  `nama_kk` varchar(100) NOT NULL,
  `no_rumah` varchar(20) NOT NULL,
  `no_hp` varchar(20) DEFAULT NULL,
  `email` varchar(100) NOT NULL,
  `password` varchar(255) NOT NULL,
  `role` enum('bendahara','warga') NOT NULL DEFAULT 'warga',
  `status_huni` varchar(30) DEFAULT 'Tetap'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`id`, `nama_kk`, `no_rumah`, `no_hp`, `email`, `password`, `role`, `status_huni`) VALUES
(1, 'Bpk. Budiarto (Bendahara)', 'A-01', '081234567890', 'bendahara@kasrt.com', '123456', 'bendahara', 'Tetap'),
(2, 'Bpk. Budi Santoso', 'C-12', '081298765432', 'warga@kasrt.com', '123456', 'warga', 'Tetap'),
(3, 'Bpk. Joko Widodo', 'A-02', '08812345678', 'jokowidodo@kasrt.com', '123456', 'warga', 'Tetap'),
(4, 'Bpk Kamil', 'B 15', '081512', 'kamil512@kasrt.com', '123456', 'warga', 'Kontrak'),
(5, 'Bpk. Budiyono', 'A-03', '0897654321', 'budiyono@kasrt.com', '111111', 'warga', 'Tetap'),
(6, 'Bpk. Risal Ahmad', 'B-08', '098765421111', 'risalahmad@kasrt.com', '123456', 'warga', 'Tetap');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `kas_keluar`
--
ALTER TABLE `kas_keluar`
  ADD PRIMARY KEY (`id`),
  ADD KEY `user_id` (`user_id`);

--
-- Indexes for table `kas_masuk`
--
ALTER TABLE `kas_masuk`
  ADD PRIMARY KEY (`id`),
  ADD KEY `user_id` (`user_id`),
  ADD KEY `kategori_id` (`kategori_id`),
  ADD KEY `metode_id` (`metode_id`);

--
-- Indexes for table `kategori_iuran`
--
ALTER TABLE `kategori_iuran`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `metode_pembayaran`
--
ALTER TABLE `metode_pembayaran`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `kas_keluar`
--
ALTER TABLE `kas_keluar`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `kas_masuk`
--
ALTER TABLE `kas_masuk`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=9;

--
-- AUTO_INCREMENT for table `kategori_iuran`
--
ALTER TABLE `kategori_iuran`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=4;

--
-- AUTO_INCREMENT for table `metode_pembayaran`
--
ALTER TABLE `metode_pembayaran`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=2;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=7;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `kas_keluar`
--
ALTER TABLE `kas_keluar`
  ADD CONSTRAINT `kas_keluar_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `kas_masuk`
--
ALTER TABLE `kas_masuk`
  ADD CONSTRAINT `kas_masuk_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kas_masuk_ibfk_2` FOREIGN KEY (`kategori_id`) REFERENCES `kategori_iuran` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kas_masuk_ibfk_3` FOREIGN KEY (`metode_id`) REFERENCES `metode_pembayaran` (`id`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
