Config = {}

--------------------------------------------------------------------------------
-- DİL YAPILANDIRMASI
--------------------------------------------------------------------------------
-- Aktif dil seçeneği: 'tr', 'en', 'de'
Config.Language = 'tr'

--------------------------------------------------------------------------------
-- GENEL YAPILANDIRMALAR
--------------------------------------------------------------------------------
-- İptal tuşları (Yalnızca 'canCancel = true' olduğunda çalışır)
-- FiveM Control ID'leri:
--   200 = ESC (INPUT_FRONTEND_PAUSE_ALTERNATE)
--   194 = BACKSPACE (INPUT_CELLPHONE_CANCEL)
-- NOT: X tuşu burada listelenmez; artık client/main.lua içinde resmi bir
-- RegisterKeyMapping ile bağlanır (Ayarlar > Tuş Atamaları > FiveM'de
-- "İşlemi İptal Et" olarak görünür ve oyuncu tarafından değiştirilebilir).
Config.CancelKeys = { 200, 194 }

-- Progress barın varsayılan ekran konumu: 'bottom' (alt), 'middle' (orta), 'top' (üst)
Config.Position = 'bottom'

--------------------------------------------------------------------------------
-- DETAYLI GÖRSEL YAPILANDIRMALAR (NUI / CSS Tarafına Aktarılır)
--------------------------------------------------------------------------------
Config.UI = {
    -- Ekranda varsayılan dikey konumlandırma: 'bottom', 'middle', 'top'
    position = 'bottom',
    
    -- Ekranın alt kısmından (bottom) veya üst kısmından (top) uzaklık (px veya vh/vw)
    screenOffsetY = '80px',

    -- Progress barın toplam genişliği (px)
    barWidth = 440,
    
    -- Progress bar segmentlerinin yüksekliği (px)
    barHeight = 14,

    -- Segment Yapılandırması (Görseldeki gibi bölünmüş bar tasarımı için)
    segmentCount = 20,          -- Toplam segment sayısı (Örn: 20 segment, her biri %5 dolum temsil eder)
    segmentGap = 2,             -- Segmentler arasındaki boşluk (px) - Daha sıkı durması için 2px yapıldı
    slantAngle = -15,           -- Segmentlerin eğiklik derecesi (Eksi değerler sağa yatık yapar, Örn: -15deg)
    segmentBorderRadius = '2px', -- Her bir segmentin köşe yuvarlaklığı

    -- Renk Tanımlamaları
    -- Aktif (dolu) segment rengi (Ölü piksel algısını engellemek için daha soluk/soft çimen yeşili yapıldı)
    activeColor = '#FFFFBC',
    
    -- Pasif (boş) segment rengi (Görseldeki soft yeşil saydam yapı)
    inactiveColor = '#0C1823',

    -- Daire Progress Bar (Circle Mode) Renkleri (Görseldeki turkuaz mavi tonu)
    circleActiveColor = '#00e5ff',
    circleInactiveColor = 'rgba(0, 229, 255, 0.12)',

    -- Saydam Yeşil Yansıma (Glow) Ayarları
    glowEnabled = true,
    reflectionColor = 'rgba(46, 204, 113, 0.15)', -- Barın altındaki yeşil saydam yansıma rengi (Yumuşatıldı)
    reflectionBlur = '12px',                       -- Alt yansımanın yayılma/bulanıklık miktarı
    reflectionHeight = '8px',                      -- Alt yansımanın yüksekliği/genişliği

    -- Metin ve Yüzde Yapılandırması
    fontFamily = "'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif",
    
    -- İşlem Adı Etiketi (Sol Üst)
    textColor = '#ffffff',        -- Metin rengi
    textSize = '14px',            -- Metin boyutu
    textWeight = '500',           -- Metin kalınlığı (400 = Normal, 500 = Medium, 600 = Semi-Bold)
    textLetterSpacing = '0.3px',  -- Harfler arası boşluk

    -- Yüzde Göstergesi (Sağ Üst)
    percentageColor = 'rgba(255, 255, 255, 0.8)', -- Yüzde metin rengi
    percentageSize = '14px',                     -- Yüzde metin boyutu
    percentageWeight = '500',                    -- Yüzde metin kalınlığı
    
    -- İptal Bilgilendirme Metni (Kullanılmıyor, görselde kaldırıldı)
    cancelHintColor = 'rgba(255, 255, 255, 0.45)',
    cancelHintSize = '11px',
}

--------------------------------------------------------------------------------
-- PERFORMANS VE DİĞER AYARLAR
--------------------------------------------------------------------------------
-- Kontrolleri engelleme döngüsünün bekleme süresi (ms)
-- 0 = Her karede bir kontrol edilir (En hassas ve önerilen)
Config.DisableControlInterval = 0

--------------------------------------------------------------------------------
-- ox_lib OTOMATİK YÖNLENDİRME (OPSİYONEL)
--------------------------------------------------------------------------------
-- ÖNEMLİ: FiveM'in güvenlik sandbox'ı, bir kaynağın başka bir kaynağın
-- dosyasına varsayılan olarak yazmasını ENGELLER. Bu yüzden bu özelliği
-- kullanmak için server.cfg dosyanıza şu satırı eklemeniz gerekir:
--
--   add_filesystem_permission nt-progress write ox_lib
--
-- Bu satır olmadan Config.AutoPatchOxLib = true olsa bile hiçbir şey
-- değişmez (native sessizce başarısız olur, hiçbir hata/hasar oluşmaz).
--
-- true  = nt-progress başlarken ox_lib'in resource/interface/client/progress.lua
--         dosyasını GÜVENLİ şekilde (yalnızca fonksiyon imzasının hemen altına
--         tek satır "yönlendirme" ekleyerek, orijinal kodu SİLMEDEN) yamalar.
--         Yama sonrası "restart ox_lib" gerekir (bkz. README).
-- false = Hiçbir dosyaya dokunulmaz. README'deki MANUEL patch'i uygulamanız
--         gerekir (tek seferlik, %100 güvenilir, sandbox kısıtlamasına takılmaz).
Config.AutoPatchOxLib = false
