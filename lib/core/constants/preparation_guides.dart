/// Panduan penyajian minuman yang disimpan secara lokal di aplikasi Buna.
///
/// Data ini terpisah dari API SampleAPIs karena API hanya menyediakan
/// judul, deskripsi, bahan, dan gambar tanpa langkah penyajian lengkap.
class PreparationGuides {
  PreparationGuides._();

  static const String unavailableMessage =
      'Preparation guide is not available yet';

  /// Langkah penyajian lokal berdasarkan `uniqueId` (`hot_<id>` / `iced_<id>`).
  static const Map<String, List<String>> guides = {
    'hot_1': [
      'Seduh kopi bubuk dengan air panas bersuhu sekitar 90–96°C.',
      'Diamkan 3–4 menit agar ekstraksi rasa keluar merata.',
      'Tuang ke cangkir hangat dan sajikan tanpa tambahan susu.',
    ],
    'hot_2': [
      'Siapkan satu shot espresso hangat di dalam cangkir.',
      'Panaskan dan kukus susu hingga bertekstur lembut dengan sedikit busa.',
      'Tuang susu hangat perlahan ke atas espresso lalu aduk ringan.',
    ],
    'hot_3': [
      'Masukkan sirup karamel ke dasar cangkir saji.',
      'Tambahkan satu shot espresso panas lalu aduk hingga sirup larut.',
      'Tuangkan susu kukus hangat dan beri sedikit busa di atasnya.',
    ],
    'hot_4': [
      'Seduh satu shot espresso ke dalam cangkir berukuran sedang.',
      'Kukus susu hingga menghasilkan lapisan busa yang tebal.',
      'Tuang susu hangat bersama busa tebalnya, taburi bubuk kakao bila suka.',
    ],
    'hot_5': [
      'Seduh satu hingga dua shot espresso segar.',
      'Tuangkan air panas ke cangkir berisi espresso untuk melunakkan intensitasnya.',
      'Sajikan selagi hangat.',
    ],
    'hot_6': [
      'Giling halus biji kopi pilihan dan padatkan di portafilter.',
      'Ekstrak dengan tekanan tinggi selama sekitar 25–30 detik.',
      'Sajikan langsung dalam cangkir kecil selagi crema masih utuh.',
    ],
    'hot_7': [
      'Siapkan satu shot espresso hangat di cangkir kecil.',
      'Tambahkan sedikit busa susu hangat di bagian atas espresso.',
      'Nikmati langsung tanpa mengaduk berlebihan.',
    ],
    'hot_8': [
      'Campurkan cokelat atau sirup cokelat dengan espresso panas.',
      'Aduk rata hingga cokelat larut sempurna.',
      'Tuangkan susu kukus hangat dan sedikit busa susu di permukaan.',
    ],
    'hot_9': [
      'Panaskan susu hingga hangat tanpa sampai mendidih.',
      'Campurkan cokelat atau bubuk kakao lalu aduk hingga lembut dan larut.',
      'Tuang ke mug hangat dan sajikan selagi masih mengepul.',
    ],
    'hot_10': [
      'Seduh teh hitam bersama jahe, kapulaga, dan kayu manis dengan air panas.',
      'Saring teh rempah ke dalam cangkir saji.',
      'Tambahkan susu kukus hangat dan pemanis sesuai selera.',
    ],
    'hot_11': [
      'Ayak bubuk matcha ke dalam mangkuk lalu tambahkan sedikit air panas.',
      'Kocok dengan whisk hingga bubuk matcha larut dan berbuih halus.',
      'Tuangkan susu hangat dan sedikit gula bila diinginkan.',
    ],
    'hot_12': [
      'Seduh kopi musiman menggunakan metode pour-over atau drip dengan air panas.',
      'Biarkan aroma buah, karamel, atau cokelat terbuka sejenak.',
      'Sajikan hangat agar karakter rasanya terasa jelas.',
    ],
    'hot_13': [
      'Seduh daun teh hitam dengan air panas selama 3–5 menit.',
      'Angkat atau saring daun teh agar rasanya tidak terlalu sepat.',
      'Sajikan hangat, polos atau dengan tambahan madu/lemon.',
    ],
    'hot_14': [
      'Isi gelas saji dengan es batu secukupnya.',
      'Tuang susu dingin dan sirup manis bila diinginkan.',
      'Tambahkan espresso di atasnya lalu aduk sebelum dinikmati.',
    ],
    'hot_15': [
      'Campurkan espresso hangat dengan cokelat hingga larut.',
      'Siapkan gelas berisi es batu dan susu dingin.',
      'Tuangkan campuran espresso cokelat ke atas susu dingin dan aduk rata.',
    ],
    'hot_16': [
      'Masukkan kopi, susu, es batu, dan sirup karamel ke dalam blender.',
      'Haluskan hingga bertekstur lembut dan tercampur merata.',
      'Tuang ke gelas lalu beri whipped cream dan saus karamel.',
    ],
    'hot_17': [
      'Masukkan kopi, susu, bubuk kakao, dan es batu ke dalam blender.',
      'Proses hingga teksturnya kental menyerupai milkshake.',
      'Tuang ke gelas saji dan lengkapi dengan whipped cream di atasnya.',
    ],
    'hot_18': [
      'Peras jeruk segar hingga memperoleh sari jeruk murni.',
      'Siapkan gelas berisi es batu.',
      'Tuangkan perasan jeruk dingin ke dalam gelas dan sajikan segera.',
    ],
    'hot_19': [
      'Campurkan perasan lemon segar, es batu, dan gula ke dalam blender.',
      'Haluskan hingga membentuk tekstur es serut yang lembut.',
      'Tuang ke gelas dingin dan sajikan selagi segar.',
    ],
    'hot_20': [
      'Campurkan perasan lemon segar dengan madu hingga larut.',
      'Tambahkan air soda dingin secara perlahan agar karbonasinya terjaga.',
      'Aduk ringan dan sajikan dingin.',
    ],
    'iced_1': [
      'Seduh kopi lalu dinginkan sejenak agar es tidak cepat mencair.',
      'Tuang kopi ke dalam gelas berisi es batu.',
      'Tambahkan krim atau gula sesuai selera lalu aduk.',
    ],
    'iced_2': [
      'Siapkan gelas saji yang sudah diisi es batu.',
      'Ekstrak satu hingga dua shot espresso dan tuangkan langsung ke atas es.',
      'Tambahkan sedikit susu, krim, atau pemanis bila suka.',
    ],
    'iced_3': [
      'Rendam kopi giling kasar dalam air suhu ruang atau dingin selama 12–24 jam.',
      'Saring ampas kopi hingga menghasilkan konsentrat cold brew yang bersih.',
      'Sajikan di atas es batu dengan tambahan air dingin atau susu.',
    ],
    'iced_4': [
      'Campurkan espresso, es batu, dan sirup ke dalam blender.',
      'Haluskan hingga tekstur es lembut dan merata.',
      'Tuang ke gelas dan tambahkan whipped cream di bagian atas.',
    ],
    'iced_5': [
      'Dinginkan konsentrat cold brew hingga benar-benar sejuk.',
      'Alirkan bersama gas nitrogen melalui tap bertekanan untuk menghasilkan buih halus.',
      'Tuang ke gelas tanpa es agar tekstur creamy tetap terjaga.',
    ],
    'iced_6': [
      'Seduh kopi atau espresso lalu dinginkan.',
      'Campurkan dengan gula dan perasan lemon segar di gelas berisi es.',
      'Aduk rata dan sajikan sebagai kopi dingin bercita rasa sitrus.',
    ],
  };

  /// Mengambil langkah penyajian lokal untuk `uniqueId`.
  /// Mengembalikan `null` jika panduan belum tersedia.
  static List<String>? getSteps(String uniqueId) {
    final steps = guides[uniqueId];
    if (steps == null || steps.isEmpty) {
      return null;
    }
    return steps;
  }
}
