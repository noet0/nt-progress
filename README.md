# 🎮 nt-progress

**Bağımsız (Standalone) Progress Bar** for FiveM (Qbox / QBCore / ESX / standalone)

Hiçbir kaynağa **sabit bağımlılığı yoktur** — tek başına, herhangi bir framework veya kütüphane olmadan çalışır. `ox_lib` bu sunucuda ayrıca kuruluysa, mevcut `lib.progressBar()` / `lib.progressCircle()` çağrılarını da **hiçbir script değişikliği yapmadan** otomatik olarak bu UI'a yönlendirir.

---

## ✨ Özellikler

- **%100 Bağımsız** — Çalışmak için hiçbir başka kaynağa ihtiyaç duymaz, tek başına `ensure` edilebilir
- **Opsiyonel ox_lib Uyumluluğu** — ox_lib kuruluysa `lib.progressBar`, `lib.progressCircle`, `lib.progressActive`, `lib.cancelProgress` otomatik yönlendirilir; kurulu değilse sessizce atlanır (hata/bekleme oluşmaz)
- **Export Tabanlı Entegrasyon** — İstemci ve sunucu tarafından `exports['nt-progress']:...` ile doğrudan çağrılabilir
- **Sunucudan Tetikleme** — Sunucu-otoriteli sistemler (crafting, tamir, kazı vb.) belirli bir oyuncuda progress başlatıp sonucu bekleyebilir
- **Premium UI** — Segmentli/eğik bar tasarımı, glow/yansıma efekti, circle mode
- **Düşük Resmon** — `requestAnimationFrame` tabanlı NUI, minimum Lua thread kullanımı
- **Async/Promise** — `Citizen.Await` + `promise` (FiveM çekirdek özelliği, harici kütüphane gerektirmez)
- **Mutex Sistemi** — Aynı anda sadece 1 progress çalışır
- **İptal Desteği** — ESC, BACKSPACE, X tuşları ile iptal (`canCancel = true`)
- **Circle Mode** — SVG tabanlı daire progress
- **3 Dil** — TR / EN / DE

---

## 📦 Kurulum

### 1. Dosyaları Kopyala
`nt-progress` klasörünü `resources/` dizinine kopyala.

### 2. server.cfg
```cfg
ensure nt-progress
```
Başka hiçbir kaynağa bağımlı olmadığı için sıralama önemli değildir. `ox_lib` kullanıyorsanız ondan önce veya sonra başlatmanız fark etmez — nt-progress, ox_lib'i çalışma anında kendisi algılar.

### 3. Hazır!
Ekstra bir kurulum adımı yok. nt-progress kendi başına, export'lar üzerinden (`exports['nt-progress']:Progress(...)`) hemen kullanılabilir.

> ⚠️ **ox_lib kullanıyorsanız:** Mevcut `lib.progressBar()` çağrılarının bu UI'a yönlendirilmesi FiveM mimarisi gereği **otomatik olarak (dosyaya dokunmadan) mümkün değildir** — aşağıdaki **"ox_lib Entegrasyonu"** bölümüne bakın, iki dakikalık tek seferlik bir adımla çözülüyor.

---

## 🔗 ox_lib Entegrasyonu

**Neden "otomatik algılama" çalışmıyor?** FiveM'de `shared_script '@ox_lib/init.lua'` ile içe aktarılan kod, onu import eden **her kaynağın kendi Lua ortamında ayrı ayrı derlenir**. Yani `lib.progressBar`, nt-progress'in dışarıdan asla göremeyeceği, her script'e özel bağımsız bir kopyadır — nt-progress ox_lib'i import etmediği sürece (ki bağımlılık istemediğimiz için etmiyor) bunu runtime'da yakalamanın hiçbir yolu yoktur. `lib.progressBar()` çağrılarını gerçekten yakalamanın tek güvenilir yolu, **ox_lib'in kendi `resource/interface/client/progress.lua` dosyasını yönlendirecek şekilde düzenlemektir** — bu, ox_lib topluluğunun bu tür entegrasyonlar için resmi olarak kullandığı yöntemdir.

### Seçenek A — Manuel Yama (önerilen, %100 güvenilir)

`ox_lib/resource/interface/client/progress.lua` dosyasını açın ve aşağıdaki **4 fonksiyonun hemen ilk satırına** şu satırları ekleyin (dosyanın geri kalanına dokunmayın):

```lua
function lib.progressBar(data)
    do return exports['nt-progress']:Progress(data) end
    -- ... (orijinal kod olduğu gibi kalır) ...
```

```lua
function lib.progressCircle(data)
    do return exports['nt-progress']:ProgressCircle(data) end
    -- ... (orijinal kod olduğu gibi kalır) ...
```

```lua
function lib.progressActive()
    do return exports['nt-progress']:IsActive() end
    -- ... (orijinal kod olduğu gibi kalır) ...
```

```lua
function lib.cancelProgress()
    do return exports['nt-progress']:Cancel() end
    -- ... (orijinal kod olduğu gibi kalır) ...
```

> `do return ... end` kullanmak önemli — Lua'da çıplak bir `return` bir bloğun **son ifadesi** olmak zorundadır; bu şekilde sarmalamak, altındaki orijinal kodu silmeden fonksiyonu erken sonlandırır.

Kaydedin, ardından konsolda **bir kez**: `restart ox_lib`. Bu kadar — sunucunuzdaki tüm script'lerin `lib.progressBar()` çağrıları artık nt-progress'e yönlenir, hiçbir script değişikliği gerekmez.

⚠️ ox_lib'i güncellediğinizde bu dosya orijinaline döner; güncelleme sonrası yamayı tekrar uygulamanız gerekir (veya aşağıdaki Seçenek B'yi kullanın).

### Seçenek B — Yarı Otomatik Yama (opsiyonel)

nt-progress, `config.lua` üzerinden bu yamayı **kendisi** de uygulayabilir. FiveM'in güvenlik sandbox'ı bir kaynağın başka bir kaynağın dosyasına yazmasını varsayılan olarak engellediği için, önce `server.cfg` dosyanıza şunu ekleyin:

```cfg
add_filesystem_permission nt-progress write ox_lib
```

Sonra `config.lua` içinde:

```lua
Config.AutoPatchOxLib = true
```

nt-progress her başladığında `progress.lua` dosyasını kontrol eder; yamalanmamışsa **sadece yukarıdaki 4 satırı** ekler (dosyanın geri kalanını silmez), zaten yamalıysa hiçbir şey yapmaz. İlk yamadan sonra **bir kez** `restart ox_lib` gerekir. Dosya tanınmayan bir yapıdaysa (farklı ox_lib fork/sürümü) hiçbir şeye dokunmadan konsola uyarı yazar — bu durumda Seçenek A'yı kullanın.

### Seçenek C — Sunucu Otoriteli Sistemler İçin

Crafting, tamir, kazı gibi **sunucu tarafından** tetiklenen sistemler için `lib.progressBar` yamasına hiç ihtiyacınız yok — doğrudan aşağıdaki "Sunucu Export'u" bölümündeki `exports['nt-progress']:Progress(source, data)` kullanılır.

---

Tüm görsel ve davranışsal ayarlar `config.lua` içindedir:

```lua
Config.Language = 'tr'                 -- 'tr' | 'en' | 'de'
Config.CancelKeys = { 200, 194, 73 }   -- ESC, BACKSPACE, X
Config.Position = 'bottom'             -- 'bottom' | 'middle' | 'top'
Config.DisableControlInterval = 0
Config.AutoPatchOxLib = false          -- bkz. "ox_lib Entegrasyonu" bölümü

Config.UI = {
    position = 'bottom',
    screenOffsetY = '80px',
    barWidth = 320,
    barHeight = 14,

    -- Segment görünümü
    segmentCount = 20,
    segmentGap = 2,
    slantAngle = -15,
    segmentBorderRadius = '2px',

    -- Renkler
    activeColor = '#FFFFBC',
    inactiveColor = '#0C1823',
    circleActiveColor = '#00e5ff',
    circleInactiveColor = 'rgba(0, 229, 255, 0.12)',

    -- Yansıma/glow
    glowEnabled = true,
    reflectionColor = 'rgba(46, 204, 113, 0.15)',
    reflectionBlur = '12px',
    reflectionHeight = '8px',

    -- Yazı tipi / metin
    fontFamily = "'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif",
    textColor = '#ffffff',
    textSize = '13px',
    textWeight = '500',
    textLetterSpacing = '0.3px',
    percentageColor = 'rgba(255, 255, 255, 0.8)',
    percentageSize = '13px',
    percentageWeight = '500',

    -- İptal ipucu metni (varsayılan CSS'te gizli)
    cancelHintColor = 'rgba(255, 255, 255, 0.45)',
    cancelHintSize = '11px',
}
```

> Bu tablo `config.lua` dosyasının birebir güncel halidir; alan adları NUI tarafına (`html/script.js`) doğrudan CSS custom property olarak aktarılır.

---

## 📖 Kullanım

### 1) ox_lib Üzerinden — patch uygulandıysa (bkz. "ox_lib Entegrasyonu")
Yukarıdaki Seçenek A veya B uygulandıktan sonra, mevcut kodunuzda hiçbir değişiklik gerekmez:

```lua
if lib.progressBar({
    duration = 5000,
    label = 'Tamir ediliyor...',
    canCancel = true,
    disable = { move = true, combat = true },
    anim = { dict = 'mini@repair', clip = 'fixing_a_ped' },
}) then
    -- Tamamlandı
else
    -- İptal edildi
end
```

### 2) İstemci Export'u (her zaman çalışır, ox_lib gerektirmez)
```lua
-- Progress Bar
local success = exports['nt-progress']:Progress({
    duration = 3000,
    label = 'Yükleniyor...',
    canCancel = true,
})

-- Progress Circle
local success = exports['nt-progress']:ProgressCircle({
    duration = 3000,
    label = 'Aranıyor...',
})

-- Aktif mi kontrol (local player)
local active = exports['nt-progress']:IsActive()

-- İptal et (local player)
exports['nt-progress']:Cancel()
```

### 3) Sunucu Export'u — belirli bir oyuncuda tetikleme (YENİ)
Server-otoriteli bir sistemin (crafting, tamir, kazı, vb.) belirli bir oyuncuda progress bar açtırıp sonucunu beklemesi gerektiğinde, kendi resource'unuzun **sunucu** tarafından:

```lua
-- server-side script içinde
local success = exports['nt-progress']:Progress(source, {
    duration = 5000,
    label = 'Kasa kırılıyor...',
    canCancel = false,
    disable = { move = true, combat = true },
})

if success then
    -- Oyuncu bekledi, ödülü sunucu tarafında ver
else
    -- İptal etti / tamamlayamadı, hiçbir şey verme
end

-- Circle mod
exports['nt-progress']:ProgressCircle(source, { duration = 3000 })

-- Belirli bir oyuncunun progress'ini sunucudan iptal et
exports['nt-progress']:Cancel(source)
```

> ⚠️ **Güvenlik notu:** Bu köprü yalnızca UI sonucunu (true/false) taşır. Progress'in tamamlanmış olması tek başına bir yetkilendirme kanıtı değildir — ödül/işlem mantığınızı her zaman kendi sunucu script'inizde ayrıca doğrulayın.

---

## 🔧 Desteklenen Parametreler

| Parametre | Tip | Açıklama |
|-----------|-----|----------|
| `duration` | number | Süre (ms) |
| `label` | string | Gösterilen metin |
| `useWhileDead` | boolean | Ölüyken kullanılabilir mi |
| `canCancel` | boolean | İptal edilebilir mi |
| `position` | string | Bu çağrıya özel konum override (`bottom`/`middle`/`top`) |
| `disable.move` | boolean | Hareket devre dışı |
| `disable.car` | boolean | Araç kontrolü devre dışı |
| `disable.combat` | boolean | Savaş devre dışı |
| `disable.mouse` | boolean | Mouse devre dışı |
| `anim.dict` | string | Animasyon dictionary |
| `anim.clip` | string | Animasyon clip |
| `anim.flags` | number | Animasyon bayrakları |
| `anim.scenario` | string | Senaryo adı (dict/clip yerine) |
| `prop.model` | string/hash | Prop modeli |
| `prop.bone` | number | Bağlanacak kemik |
| `prop.pos` | vec3 | Pozisyon offset |
| `prop.rot` | vec3 | Rotasyon offset |
| `propTwo` | table | İkinci prop (aynı format) |

---

## 📂 Dosya Yapısı

```
nt-progress/
├── fxmanifest.lua          # Resource manifest (bağımlılık YOK)
├── config.lua              # Konfigürasyon
├── client/
│   ├── main.lua            # Ana mantık + export'lar + sunucu-tetikleme event'leri
│   └── anim.lua            # Animasyon & prop yönetimi (standalone yükleme fonksiyonları)
├── server/
│   └── main.lua            # Sunucu köprüsü (server -> client -> server) + opsiyonel ox_lib yamalayıcı
├── html/
│   ├── index.html          # NUI sayfası
│   ├── style.css           # Progress bar stilleri
│   └── script.js           # Animasyon mantığı
├── locales/
│   ├── tr.json / en.json / de.json
└── README.md
```

---

## 🔌 Diğer Sistemlere Entegrasyon Özeti

| Senaryo | Yöntem |
|---|---|
| Client script'iniz progress başlatacak | `exports['nt-progress']:Progress(data)` |
| Server script'iniz belirli bir oyuncuda progress başlatacak | `exports['nt-progress']:Progress(source, data)` |
| Mevcut script'leriniz zaten `lib.progressBar` kullanıyor ve ox_lib kurulu | "ox_lib Entegrasyonu" bölümündeki tek seferlik yamayı uygulayın, sonrası otomatik |
| ox_lib kurulu değil / kullanmıyorsunuz | Sorun yok, resource tamamen standalone çalışır |

---

## 📊 Performans

- NUI: `requestAnimationFrame` tabanlı (~60fps)
- Lua: Minimum thread kullanımı, sonsuz döngü/bekleme riski yok
- Kontrol devre dışı bırakma: Yapılandırılabilir interval
- Promise tabanlı async: Thread bloke etmez

---

## 📝 Lisans

Bu script LNV tarafından geliştirilmiştir.
