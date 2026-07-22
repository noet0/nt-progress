/**
 * nt-progress - NUI Script
 * Progress bar animasyon yönetimi, Lua <-> NUI iletişimi
 */

(() => {
    'use strict';

    // ----- DOM ELEMENTS -----
    const wrapper           = document.getElementById('progress-wrapper');
    const header            = document.getElementById('progress-header');
    const label             = document.getElementById('progress-label');
    const percentageText    = document.getElementById('progress-percentage');
    const track             = document.getElementById('progress-track');
    const segmentsContainer = document.getElementById('progress-segments');
    const reflection        = document.getElementById('progress-reflection');
    const cancelHint        = document.getElementById('cancel-hint');

    // ----- STATE -----
    let animationFrame  = null;
    let startTime       = null;
    let duration        = 0;
    let isActive        = false;
    let isCircle        = false;
    let totalSegments   = 20;

    // ----- CSS CUSTOM PROPERTIES -----
    function applyUIConfig(ui) {
        if (!ui) return;

        const root = document.documentElement;

        if (ui.screenOffsetY)     root.style.setProperty('--screen-offset-y', ui.screenOffsetY);
        if (ui.barWidth)          root.style.setProperty('--bar-width', ui.barWidth + 'px');
        if (ui.barHeight)         root.style.setProperty('--bar-height', ui.barHeight + 'px');
        
        // Segment properties
        if (ui.segmentGap)        root.style.setProperty('--segment-gap', ui.segmentGap + 'px');
        if (ui.slantAngle !== undefined) root.style.setProperty('--slant-angle', ui.slantAngle);
        if (ui.segmentBorderRadius) root.style.setProperty('--segment-border-radius', ui.segmentBorderRadius);
        
        // Color variables
        if (ui.activeColor)       root.style.setProperty('--active-color', ui.activeColor);
        if (ui.inactiveColor)     root.style.setProperty('--inactive-color', ui.inactiveColor);
        if (ui.circleActiveColor) root.style.setProperty('--circle-active-color', ui.circleActiveColor);
        if (ui.circleInactiveColor) root.style.setProperty('--circle-inactive-color', ui.circleInactiveColor);
        if (ui.reflectionColor)   root.style.setProperty('--reflection-color', ui.reflectionColor);
        if (ui.reflectionBlur)    root.style.setProperty('--reflection-blur', ui.reflectionBlur);
        if (ui.reflectionHeight)  root.style.setProperty('--reflection-height', ui.reflectionHeight);

        // Glow toggle
        if (reflection) {
            if (ui.glowEnabled === false) {
                reflection.style.display = 'none';
            } else {
                reflection.style.display = 'block';
            }
        }

        // Header and Typography properties
        if (ui.fontFamily)        root.style.setProperty('--font-family', ui.fontFamily);
        if (ui.textColor)         root.style.setProperty('--text-color', ui.textColor);
        if (ui.textSize)          root.style.setProperty('--text-size', ui.textSize);
        if (ui.textWeight)        root.style.setProperty('--text-weight', ui.textWeight);
        if (ui.textLetterSpacing) root.style.setProperty('--text-letter-spacing', ui.textLetterSpacing);

        if (ui.percentageColor)   root.style.setProperty('--percentage-color', ui.percentageColor);
        if (ui.percentageSize)    root.style.setProperty('--percentage-size', ui.percentageSize);
        if (ui.percentageWeight)  root.style.setProperty('--percentage-weight', ui.percentageWeight);

        if (ui.cancelHintColor)   root.style.setProperty('--cancel-hint-color', ui.cancelHintColor);
        if (ui.cancelHintSize)    root.style.setProperty('--cancel-hint-size', ui.cancelHintSize);

        // Position
        wrapper.classList.remove('position-top', 'position-middle');
        if (ui.position === 'top') {
            wrapper.classList.add('position-top');
        } else if (ui.position === 'middle') {
            wrapper.classList.add('position-middle');
        }
    }

    // ----- DYNAMIC SEGMENT GENERATION -----
    function generateSegments(count) {
        segmentsContainer.innerHTML = '';
        totalSegments = count || 20;
        for (let i = 0; i < totalSegments; i++) {
            const seg = document.createElement('div');
            seg.className = 'segment';
            segmentsContainer.appendChild(seg);
        }
    }

    // ----- ANIMATION LOOP -----
    function animateProgress(timestamp) {
        if (!isActive) return;

        if (!startTime) startTime = timestamp;
        const elapsed = timestamp - startTime;
        const progress = Math.min(elapsed / duration, 1);
        const percent = progress * 100;

        // Yüzde metnini güncelle
        if (percentageText && !isCircle) {
            percentageText.textContent = Math.round(percent) + '%';
        }

        // Segmentleri güncelle (snapping style)
        if (!isCircle) {
            const activeCount = Math.round(progress * totalSegments);
            const segments = segmentsContainer.children;
            for (let i = 0; i < segments.length; i++) {
                if (i < activeCount) {
                    segments[i].classList.add('active');
                } else {
                    segments[i].classList.remove('active');
                }
            }

            // Alt kısımdaki yeşil yansıma genişliğini güncelle
            if (reflection) {
                reflection.style.width = percent + '%';
            }
        }

        // Circle mode
        if (isCircle) {
            updateCircle(progress);
        }

        if (progress < 1) {
            animationFrame = requestAnimationFrame(animateProgress);
        } else {
            // Tamamlandı
            if (!isCircle) {
                const segments = segmentsContainer.children;
                for (let i = 0; i < segments.length; i++) {
                    segments[i].classList.add('active');
                }
                if (reflection) reflection.style.width = '100%';
                if (percentageText) percentageText.textContent = '100%';
            }
            onComplete();
        }
    }

    // ----- CIRCLE PROGRESS -----
    function createCircleSVG() {
        let circleContainer = document.getElementById('circle-progress');
        if (!circleContainer) {
            circleContainer = document.createElement('div');
            circleContainer.id = 'circle-progress';
            circleContainer.innerHTML = `
                <svg viewBox="0 0 80 80">
                    <circle class="circle-bg" cx="40" cy="40" r="35" />
                    <circle class="circle-fill" cx="40" cy="40" r="35" />
                </svg>
                <span class="circle-percentage">0%</span>
            `;
            wrapper.querySelector('#progress-container').insertBefore(
                circleContainer,
                cancelHint
            );
        }
        return circleContainer;
    }

    function updateCircle(progress) {
        const circleContainer = document.getElementById('circle-progress');
        if (!circleContainer) return;

        const circleFill = circleContainer.querySelector('.circle-fill');
        const percentText = circleContainer.querySelector('.circle-percentage');

        if (circleFill) {
            const circumference = 2 * Math.PI * 35; // ~219.91
            const offset = circumference * (1 - progress);
            circleFill.style.strokeDasharray = circumference;
            circleFill.style.strokeDashoffset = offset;
        }

        if (percentText) {
            percentText.textContent = Math.round(progress * 100) + '%';
        }
    }

    // ----- COMPLETE -----
    function onComplete() {
        if (!isActive) return;
        isActive = false;

        // Tamamlama efekti
        wrapper.classList.add('completed');

        setTimeout(() => {
            hideProgress();
            // Lua'ya bildir
            fetch(`https://${GetParentResourceName()}/progressComplete`, {
                method: 'POST',
                body: JSON.stringify({})
            }).catch(() => {});
        }, 350);
    }

    // ----- CANCEL -----
    function onCancel() {
        if (!isActive) return;
        isActive = false;

        // Animasyonu durdur
        if (animationFrame) {
            cancelAnimationFrame(animationFrame);
            animationFrame = null;
        }

        // İptal efekti
        wrapper.classList.add('cancelled');

        setTimeout(() => {
            hideProgress();
        }, 300);
    }

    // ----- SHOW / HIDE -----
    function showProgress() {
        // Önceki sınıfları temizle
        wrapper.classList.remove('hidden', 'slide-out', 'cancelled', 'completed', 'circle-mode');

        // Circle mode
        if (isCircle) {
            wrapper.classList.add('circle-mode');
            createCircleSVG();
        }

        // Göster
        wrapper.classList.add('slide-in', 'visible');
    }

    function hideProgress() {
        // NOT: 'completed'/'cancelled' class'ları BURADA kaldırılmaz.
        // Bu class'lar segmentlere "forwards" dolduran bir opacity animasyonu
        // uygular (completeFlash/cancelFlash). Class hemen kaldırılırsa,
        // tarayıcı animasyonun "donmuş" son halini (opacity: 0) iptal edip
        // segmenti aniden normal (opacity: 1) haline döndürür — bu da
        // slide-out animasyonu başlarken barın bir anlığına yeniden
        // görünüp sonra kaybolması (flicker) sorununa yol açar.
        // Bu yüzden bu class'lar, wrapper tamamen görünmez hale geldikten
        // (slide-out bittikten) SONRA, resetState() ile birlikte temizlenir.
        wrapper.classList.remove('slide-in', 'visible');
        wrapper.classList.add('slide-out');

        setTimeout(() => {
            wrapper.classList.remove('slide-out', 'cancelled', 'completed');
            wrapper.classList.add('hidden');
            resetState();
        }, 250);
    }

    function resetState() {
        if (animationFrame) {
            cancelAnimationFrame(animationFrame);
            animationFrame = null;
        }
        startTime = null;
        duration = 0;
        isActive = false;
        isCircle = false;

        // Reset segments
        segmentsContainer.innerHTML = '';
        if (reflection) {
            reflection.style.width = '0%';
        }
        if (percentageText) {
            percentageText.textContent = '0%';
        }

        // Circle sıfırla
        const circleFill = document.querySelector('#circle-progress .circle-fill');
        const percentText = document.querySelector('#circle-progress .circle-percentage');
        if (circleFill) {
            circleFill.style.strokeDashoffset = 220;
        }
        if (percentText) {
            percentText.textContent = '0%';
        }

        // Sınıfları temizle
        wrapper.classList.remove('circle-mode', 'cancelled', 'completed');

        // Cancel hint gizle
        cancelHint.classList.remove('visible');
        cancelHint.classList.add('hidden');

        // Label temizle
        label.textContent = '';
    }

    // ----- NUI MESSAGE HANDLER -----
    window.addEventListener('message', (event) => {
        const data = event.data;

        switch (data.action) {
            case 'start':
                startProgress(data);
                break;

            case 'cancel':
                onCancel();
                break;

            case 'complete':
                onComplete();
                break;
        }
    });

    function startProgress(data) {
        // Zaten aktifse önce temizle
        if (isActive) {
            resetState();
        }

        // Ayarları uygula
        if (data.ui) {
            applyUIConfig(data.ui);
        }

        // State
        duration = data.duration || 5000;
        isCircle = data.isCircle || false;
        isActive = true;
        startTime = null;

        // Label
        label.textContent = data.label || '';

        // Generate segments if not in circle mode
        if (!isCircle) {
            generateSegments(data.ui ? data.ui.segmentCount : 20);
            if (percentageText) {
                percentageText.style.display = 'block';
                percentageText.textContent = '0%';
            }
            if (header) {
                header.style.display = 'flex';
                header.style.textAlign = '';
            }
        } else {
            if (percentageText) {
                percentageText.style.display = 'none';
            }
            if (header) {
                header.style.display = 'block';
                header.style.textAlign = 'center';
            }
        }

        // Cancel hint
        if (data.canCancel) {
            cancelHint.classList.remove('hidden');
            cancelHint.classList.add('visible');
            
            // Set customized/localized cancel hint text
            if (data.cancelHint) {
                const keyMatch = data.cancelHint.match(/\[(.*?)\]/);
                if (keyMatch) {
                    const keyName = keyMatch[1];
                    const cleanText = data.cancelHint.replace(`[${keyName}]`, "").trim();
                    cancelHint.innerHTML = `<span class="cancel-key">${keyName}</span> ${cleanText}`;
                } else {
                    cancelHint.textContent = data.cancelHint;
                }
            } else {
                cancelHint.innerHTML = `<span class="cancel-key">ESC</span> İptal`;
            }
        } else {
            cancelHint.classList.remove('visible');
            cancelHint.classList.add('hidden');
        }

        // Göster
        showProgress();

        // Animasyonu başlat
        animationFrame = requestAnimationFrame(animateProgress);
    }

    // ----- RESOURCE NAME HELPER -----
    function GetParentResourceName() {
        return window.GetParentResourceName ? window.GetParentResourceName() : 'nt-progress';
    }

})();
