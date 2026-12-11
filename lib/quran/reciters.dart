/// القرّاء: نفس اللي في تطبيق أذكاري، والتلاوات من EveryAyah.com (ملف mp3 لكل آية).
/// رقم القارئ (id) بيتحفظ في الإعدادات وبيتسجّل في التحليلات (`reciter_<id>`)، فمايتغيرش.
/// الرقم 10 حروف بالكتير: اسم العدّاد بيتقص عند 30 حرف، ولو اتنين اتقصّوا لنفس الاسم يتحسبوا قارئ واحد.
/// الفولدر هو اسمه على EveryAyah.com بالظبط، وtool/check_reciters.sh بيتأكد إن روابطه شغالة.
class Reciter {
  final String id;
  final String nameAr;
  final String nameEn;
  final String folder;
  const Reciter(this.id, this.nameAr, this.nameEn, this.folder);
}

const reciters = <Reciter>[
  Reciter('alafasy', 'مشاري راشد العفاسي', 'Mishary Rashid Alafasy', 'Alafasy_128kbps'),
  Reciter('husary', 'محمود خليل الحصري', 'Mahmoud Khalil Al-Husary', 'Husary_128kbps'),
  Reciter('minshawi', 'محمد صديق المنشاوي', 'Mohamed Siddiq Al-Minshawi', 'Minshawy_Murattal_128kbps'),
  Reciter('abdulbasit', 'عبد الباسط عبد الصمد', 'Abdul Basit Abdul Samad', 'Abdul_Basit_Murattal_192kbps'),
  Reciter('maher', 'ماهر المعيقلي', 'Maher Al-Muaiqly', 'MaherAlMuaiqly128kbps'),
  Reciter('sudais', 'عبد الرحمن السديس', 'Abdurrahman As-Sudais', 'Abdurrahmaan_As-Sudais_192kbps'),
  Reciter('shuraym', 'سعود الشريم', 'Saud Ash-Shuraim', 'Saood_ash-Shuraym_128kbps'),
  Reciter('ghamdi', 'سعد الغامدي', 'Saad Al-Ghamdi', 'Ghamadi_40kbps'),
  Reciter('dossari', 'ياسر الدوسري', 'Yasser Al-Dosari', 'Yasser_Ad-Dussary_128kbps'),
  Reciter('hudhaify', 'علي الحذيفي', 'Ali Al-Hudhaify', 'Hudhaify_128kbps'),
  Reciter('qatami', 'ناصر القطامي', 'Nasser Al-Qatami', 'Nasser_Alqatami_128kbps'),
  Reciter('basit_mj', 'عبد الباسط عبد الصمد (مجوّد)', 'Abdul Basit (Mujawwad)', 'Abdul_Basit_Mujawwad_128kbps'),
];

Reciter reciterById(String? id) => reciters.firstWhere((r) => r.id == id, orElse: () => reciters.first);

String _pad3(int n) => n.toString().padLeft(3, '0');

/// اسم ملف الآية على EveryAyah.com وعلى الموبايل: رقم السورة 3 خانات + رقم الآية 3 خانات
String ayahFileName(int surah, int ayah) => '${_pad3(surah)}${_pad3(ayah)}.mp3';

String ayahUrl(Reciter r, int surah, int ayah) => 'https://everyayah.com/data/${r.folder}/${ayahFileName(surah, ayah)}';

/// عنصر في قائمة تشغيل السورة: آية، أو البسملة قبل أولها (ملف الفاتحة 1:1 نفسه)
class AyahRef {
  final int surah;
  final int ayah;
  final bool bismillah;
  const AyahRef(this.surah, this.ayah, {this.bismillah = false});

  /// الملف اللي بيتشغّل فعلًا: البسملة = آية 1 من الفاتحة
  int get fileSurah => bismillah ? 1 : surah;
  int get fileAyah => bismillah ? 1 : ayah;

  @override
  bool operator ==(Object other) =>
      other is AyahRef && other.surah == surah && other.ayah == ayah && other.bismillah == bismillah;

  @override
  int get hashCode => Object.hash(surah, ayah, bismillah);

  @override
  String toString() => bismillah ? '$surah:bismillah' : '$surah:$ayah';
}

/// قائمة تشغيل السورة كاملة بالترتيب، والبسملة في أولها لو السورة ليها بسملة
List<AyahRef> surahPlaylist(int surah, int ayahs, {required bool bismillahBefore}) => [
      if (bismillahBefore) AyahRef(surah, 0, bismillah: true),
      for (var a = 1; a <= ayahs; a++) AyahRef(surah, a),
    ];
