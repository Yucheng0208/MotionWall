import strings from './strings.json' with { type: 'json' }

export const languages = [
  ['zh-Hant', '繁體中文（臺灣）'], ['zh-Hans', '简体中文'], ['en', 'English'], ['ja', '日本語'], ['ko', '한국어'],
  ['ms', 'Bahasa Melayu'], ['id', 'Bahasa Indonesia'], ['vi', 'Tiếng Việt'], ['th', 'ไทย'],
]

/** Texts that differ from the macOS app. `{os}` becomes Windows or Linux. */
export const own = {
  saveLowPower: {
    en: 'When the system’s power saver is on', 'zh-Hant': '系統的省電模式開啟時', 'zh-Hans': '系统的省电模式开启时',
    ja: 'システムの省電力モードがオンのとき', ko: '시스템 절전 모드가 켜져 있을 때', ms: 'Apabila penjimat kuasa sistem dihidupkan',
    id: 'Saat penghemat daya sistem aktif', vi: 'Khi chế độ tiết kiệm pin của hệ thống đang bật', th: 'เมื่อเปิดโหมดประหยัดพลังงานของระบบ',
  },
  lockExplain: {
    en: 'Sets one frame of a wallpaper as the {os} Lock Screen picture. The original picture is kept and can be restored at any time.',
    'zh-Hant': '把桌布的其中一個 Frame 設為 {os} 的鎖定畫面。原本的圖片會先備份，可以隨時還原。',
    'zh-Hans': '把壁纸的其中一帧设为 {os} 的锁定屏幕。原来的图片会先备份，可以随时还原。',
    ja: '壁紙の1フレームを{os}のロック画面に設定します。元の画像は保存され、いつでも元に戻せます。',
    ko: '배경화면의 한 프레임을 {os} 잠금 화면 그림으로 설정합니다. 원래 그림은 보관되며 언제든지 복원할 수 있습니다.',
    ms: 'Menetapkan satu bingkai kertas dinding sebagai gambar Skrin Kunci {os}. Gambar asal disimpan dan boleh dipulihkan pada bila-bila masa.',
    id: 'Menjadikan satu bingkai wallpaper sebagai gambar Layar Terkunci {os}. Gambar asli disimpan dan dapat dipulihkan kapan saja.',
    vi: 'Đặt một khung hình của hình nền làm ảnh màn hình khóa {os}. Ảnh ban đầu được giữ lại và có thể khôi phục bất cứ lúc nào.',
    th: 'ตั้งหนึ่งเฟรมของภาพพื้นหลังเป็นภาพหน้าจอล็อกของ {os} ระบบจะเก็บภาพเดิมไว้และกู้คืนได้ทุกเมื่อ',
  },
  lockApplied: {
    en: 'Applied. Lock the screen to see it.', 'zh-Hant': '已套用。鎖定螢幕即可查看。', 'zh-Hans': '已应用。锁定屏幕即可查看。',
    ja: '適用しました。画面をロックすると確認できます。', ko: '적용했습니다. 화면을 잠그면 볼 수 있습니다.',
    ms: 'Telah digunakan. Kunci skrin untuk melihatnya.', id: 'Diterapkan. Kunci layar untuk melihatnya.',
    vi: 'Đã áp dụng. Khóa màn hình để xem.', th: 'นำไปใช้แล้ว ล็อกหน้าจอเพื่อดูผล',
  },
  lockFailed: {
    en: 'The Lock Screen picture could not be changed on this system.', 'zh-Hant': '無法在這個系統上變更鎖定畫面。', 'zh-Hans': '无法在此系统上更改锁定屏幕。',
    ja: 'このシステムではロック画面を変更できませんでした。', ko: '이 시스템에서는 잠금 화면을 변경할 수 없습니다.',
    ms: 'Gambar Skrin Kunci tidak dapat ditukar pada sistem ini.', id: 'Gambar Layar Terkunci tidak dapat diubah di sistem ini.',
    vi: 'Không thể thay đổi màn hình khóa trên hệ thống này.', th: 'เปลี่ยนภาพหน้าจอล็อกบนระบบนี้ไม่ได้',
  },
  startersHint: {
    en: 'Click one to create it on this computer and use it.', 'zh-Hant': '點一下，就會在這台電腦上產生並套用。', 'zh-Hans': '点一下，就会在这台电脑上生成并应用。',
    ja: 'クリックすると、このコンピュータで作成して適用します。', ko: '클릭하면 이 컴퓨터에서 만들어 적용합니다.',
    ms: 'Klik satu untuk menciptanya pada komputer ini dan menggunakannya.', id: 'Klik salah satu untuk membuatnya di komputer ini dan memakainya.',
    vi: 'Bấm vào một mục để tạo trên máy tính này và sử dụng.', th: 'คลิกเพื่อสร้างบนคอมพิวเตอร์เครื่องนี้และใช้งาน',
  },
  locationHint: {
    en: 'Used by HEICs that follow the sun. Leave empty to estimate from your time zone. Stored only on this computer.',
    'zh-Hant': '供依太陽位置變換的 HEIC 使用。留空時依時區估算，位置只存在這台電腦。',
    'zh-Hans': '供根据太阳位置变化的 HEIC 使用。留空时根据时区估算，位置只保存在这台电脑上。',
    ja: '太陽の位置で変化するHEICに使います。空欄の場合はタイムゾーンから推定します。このコンピュータにのみ保存されます。',
    ko: '태양 위치에 따라 바뀌는 HEIC에 사용합니다. 비워 두면 시간대로 추정합니다. 이 컴퓨터에만 저장됩니다.',
    ms: 'Digunakan oleh HEIC yang mengikut matahari. Biarkan kosong untuk anggaran daripada zon waktu. Disimpan pada komputer ini sahaja.',
    id: 'Dipakai oleh HEIC yang mengikuti matahari. Kosongkan untuk memperkirakan dari zona waktu. Hanya disimpan di komputer ini.',
    vi: 'Dùng cho HEIC thay đổi theo mặt trời. Để trống để ước tính theo múi giờ. Chỉ lưu trên máy tính này.',
    th: 'ใช้กับ HEIC ที่เปลี่ยนตามดวงอาทิตย์ เว้นว่างไว้เพื่อประมาณจากเขตเวลา จัดเก็บบนคอมพิวเตอร์เครื่องนี้เท่านั้น',
  },
}

/** The system's own language when MotionWall has it, and English for every other language. */
export function resolveLanguage(choice, preferred = []) {
  if (languages.some(([code]) => code === choice)) return choice
  const parts = (preferred[0] ?? '').split(/[-_.]/)
  const base = parts[0].toLowerCase()
  if (base === 'zh') {
    if (parts.includes('Hant')) return 'zh-Hant'
    if (parts.includes('Hans')) return 'zh-Hans'
    return parts.some(p => ['TW', 'HK', 'MO'].includes(p)) ? 'zh-Hant' : 'zh-Hans'
  }
  const code = base === 'in' ? 'id' : base // "in" is the old code for Indonesian.
  return languages.some(([known]) => known === code) ? code : 'en'
}

export function text(key, language, os) {
  const row = own[key] ?? strings[key]
  if (!row) return key
  const value = row[language] ?? row.en
  if (own[key]) return value.replaceAll('{os}', os)
  return value.replaceAll('macOS', key === 'tagline' ? os : 'MotionWall')
}
