/* ==========================================================================
   Keepsake Download Page — Interactive Preview, Style Switcher & Release Sync
   ========================================================================== */

(() => {
  'use strict';

  /* ------------------------------------------------------------------------
     1. Interactive Phone Bookshelf -> Album Page Preview
     ------------------------------------------------------------------------ */
  const ALBUMS = {
    istanbul: {
      title: 'İstanbul 2026',
      theme: 'polaroid',
      pages: [
        {
          photo: 'assets/samples/istanbul_sunset.jpg',
          date: '14 EKİM 2026',
          note: "Vapurun arka güvertesinden Galata'ya gün batımı. Martı sesleri ve ılık sonbahar rüzgarı...",
          sticker: 'assets/stickers/turkiye-16.webp',
        },
        {
          photo: 'assets/samples/aegean_cafe.jpg',
          date: '18 EKİM 2026',
          note: 'Dar taş sokakta ince belli çay molası. Begonvillerin gölgesi tüm masaya vuruyordu.',
          sticker: 'assets/stickers/turkiye-05.webp',
        },
      ],
    },
    ege: {
      title: 'Ege Notları',
      theme: 'scrapbook',
      pages: [
        {
          photo: 'assets/samples/aegean_cafe.jpg',
          date: '22 HAZİRAN 2026',
          note: 'Sabah rüzgarında çiçek kokusu, mavi ahşap masa ve saatlerin durduğu o sakin öğleden sonra.',
          sticker: 'assets/stickers/botanical-03.webp',
        },
        {
          photo: 'assets/samples/istanbul_sunset.jpg',
          date: '25 HAZİRAN 2026',
          note: 'Dönüş yolunda günbatımına yakalanmak — en güzel anılar hep plansız olanlar.',
          sticker: 'assets/stickers/botanical-10.webp',
        },
      ],
    },
    gece: {
      title: 'Gece Yürüyüşü',
      theme: 'minimal',
      pages: [
        {
          photo: 'assets/samples/istanbul_sunset.jpg',
          date: '03 KASIM 2026',
          note: 'Şehir ışıkları suya düşerken Karaköy iskelesinde kısa bir duraklama.',
          sticker: 'assets/stickers/midnight-01.webp',
        },
        {
          photo: 'assets/samples/aegean_cafe.jpg',
          date: '09 KASIM 2026',
          note: 'Sessiz bir taş avlu, sıcak bir bardak çay ve günün son ışıkları.',
          sticker: 'assets/stickers/lavender-02.webp',
        },
      ],
    },
  };

  const viewer = document.getElementById('phone-viewer');
  const viewerTitle = document.getElementById('viewer-album-title');
  const viewerCard = document.getElementById('viewer-page-card');
  const viewerPhoto = document.getElementById('viewer-photo');
  const viewerDate = document.getElementById('viewer-date');
  const viewerNote = document.getElementById('viewer-note');
  const viewerSticker = document.getElementById('viewer-sticker');
  const viewerPageNum = document.getElementById('viewer-page-num');
  const viewerBackBtn = document.getElementById('viewer-back-btn');
  const viewerTurnBtn = document.getElementById('viewer-turn-btn');
  const phoneFabBtn = document.getElementById('phone-fab-btn');
  const phoneDecorHint = document.getElementById('phone-decor-hint');

  let currentAlbumKey = 'istanbul';
  let currentPageIdx = 0;

  function renderViewerPage(animate) {
    const album = ALBUMS[currentAlbumKey] || ALBUMS.istanbul;
    const page = album.pages[currentPageIdx];
    const apply = () => {
      viewer.dataset.theme = album.theme;
      viewerTitle.textContent = album.title;
      viewerPhoto.src = page.photo;
      viewerDate.textContent = page.date;
      viewerNote.textContent = page.note;
      viewerSticker.src = page.sticker;
      viewerPageNum.textContent = `Sayfa ${currentPageIdx + 1} / ${album.pages.length}`;
    };

    if (!animate) {
      apply();
      return;
    }

    viewerCard.classList.add('is-turning');
    window.setTimeout(() => {
      apply();
      viewerCard.classList.remove('is-turning');
    }, 180);
  }

  function openAlbum(key) {
    currentAlbumKey = ALBUMS[key] ? key : 'istanbul';
    currentPageIdx = 0;
    renderViewerPage(false);
    viewer.classList.add('is-open');
    viewer.setAttribute('aria-hidden', 'false');
  }

  function closeAlbum() {
    viewer.classList.remove('is-open');
    viewer.setAttribute('aria-hidden', 'true');
  }

  document.querySelectorAll('[data-open-album]').forEach((btn) => {
    btn.addEventListener('click', () => openAlbum(btn.dataset.openAlbum));
  });

  if (viewerBackBtn) viewerBackBtn.addEventListener('click', closeAlbum);
  if (phoneFabBtn) phoneFabBtn.addEventListener('click', () => openAlbum('ege'));
  if (phoneDecorHint) phoneDecorHint.addEventListener('click', () => openAlbum('istanbul'));

  if (viewerTurnBtn) {
    viewerTurnBtn.addEventListener('click', () => {
      const album = ALBUMS[currentAlbumKey];
      currentPageIdx = (currentPageIdx + 1) % album.pages.length;
      renderViewerPage(true);
    });
  }

  /* ------------------------------------------------------------------------
     2. Interactive 3-Style Switcher (Polaroid / Anı Defteri / Minimalist)
     ------------------------------------------------------------------------ */
  const STYLES = {
    polaroid: {
      cover: 'assets/covers/cover_burgundy.jpg',
      coverAlt: 'Polaroid bordo çiçekli albüm kapağı',
      ribbon: '#B5513A',
      bookTitle: 'İstanbul 2026',
      bookSub: 'Polaroid Tarzı · 12 Sayfa',
      kicker: 'Klasik Sıcaklık',
      title: 'Polaroid',
      desc: 'Bordo çiçek desenli cilt kapağı, kırık beyaz polaroid fotoğraf baskıları, hafif eğimli çerçeveler ve Playfair başlıklarla zamansız bir fotoğraf albümü hissi.',
      photo: 'assets/samples/istanbul_sunset.jpg',
      note: '“Boğazın serin rüzgarı ve gökyüzünde altın bir çizgi...”',
      swatches: ['#6B3F2E', '#FFFCF6', '#A9553E'],
      swatchLabel: 'Bordo Cilt • Krem Kağıt • Caveat El Yazısı',
    },
    scrapbook: {
      cover: 'assets/covers/cover_botanical.jpg',
      coverAlt: 'Anı Defteri botanik keten albüm kapağı',
      ribbon: '#C27C4E',
      bookTitle: 'Ege Notları',
      bookSub: 'Anı Defteri · 16 Sayfa',
      kicker: 'Samimi El İşi',
      title: 'Anı Defteri',
      desc: 'Botanik keten kapak, üstten yapıştırılan pastel washi bant detayları, sıcak kraft tonlu sayfalar ve el yazısı notlarla gerçek bir hatıra defteri atmosferi.',
      photo: 'assets/samples/aegean_cafe.jpg',
      note: '“Begonvil gölgesinde çay ve hiç acele etmeyen bir yaz ikindisi.”',
      swatches: ['#4B624E', '#FCF6E8', '#A9C49C'],
      swatchLabel: 'Adaçayı Cilt • Washi Bant • Samimi Notlar',
    },
    minimal: {
      cover: 'assets/covers/cover_night.jpg',
      coverAlt: 'Minimalist gece mavisi albüm kapağı',
      ribbon: '#4B5563',
      bookTitle: 'Gece Yürüyüşü',
      bookSub: 'Minimalist · 9 Sayfa',
      kicker: 'Modern Dergi Düzeni',
      title: 'Minimalist',
      desc: 'Gece mavisi kapak, saf beyaz galeri sayfaları, düz hizalı çerçevesiz fotoğraflar ve yalın tipografi ile yalnızca fotoğraflarını öne çıkaran modern tasarım.',
      photo: 'assets/samples/istanbul_sunset.jpg',
      note: 'Karaköy iskelesi, 19:38 — gün batımının suya bıraktığı son yansımalar.',
      swatches: ['#2B3038', '#FFFFFF', '#4B5563'],
      swatchLabel: 'Gece Cilt • Saf Beyaz • Yalın Tipografi',
    },
  };

  const styleTabs = document.querySelectorAll('.style-tab');
  const styleCoverImg = document.getElementById('style-cover-img');
  const styleRibbon = document.getElementById('style-ribbon');
  const styleBookTitle = document.getElementById('style-book-title');
  const styleBookSub = document.getElementById('style-book-sub');
  const styleKicker = document.getElementById('style-kicker');
  const styleTitle = document.getElementById('style-title');
  const styleDesc = document.getElementById('style-desc');
  const stylePagePreview = document.getElementById('style-page-preview');
  const styleSamplePhoto = document.getElementById('style-sample-photo');
  const styleSampleNote = document.getElementById('style-sample-note');
  const styleSwatches = document.getElementById('style-swatches');

  function setStyle(styleKey) {
    const data = STYLES[styleKey];
    if (!data) return;

    styleTabs.forEach((tab) => {
      const active = tab.dataset.style === styleKey;
      tab.classList.toggle('is-active', active);
      tab.setAttribute('aria-selected', String(active));
    });

    styleCoverImg.src = data.cover;
    styleCoverImg.alt = data.coverAlt;
    styleRibbon.style.background = data.ribbon;
    styleBookTitle.textContent = data.bookTitle;
    styleBookSub.textContent = data.bookSub;
    styleKicker.textContent = data.kicker;
    styleTitle.textContent = data.title;
    styleDesc.textContent = data.desc;
    stylePagePreview.dataset.theme = styleKey;
    styleSamplePhoto.src = data.photo;
    styleSampleNote.textContent = data.note;

    styleSwatches.innerHTML =
      data.swatches
        .map((hex) => `<span class="swatch-dot" style="background:${hex};"></span>`)
        .join('') + `<span class="swatch-label">${data.swatchLabel}</span>`;
  }

  styleTabs.forEach((tab) => {
    tab.addEventListener('click', () => setStyle(tab.dataset.style));
  });

  /* ------------------------------------------------------------------------
     3. Sticker Category Filter
     ------------------------------------------------------------------------ */
  const stickerFilterBtns = document.querySelectorAll('[data-sticker-filter]');
  const stickerCells = document.querySelectorAll('#sticker-board .sticker-cell');

  stickerFilterBtns.forEach((btn) => {
    btn.addEventListener('click', () => {
      const cat = btn.dataset.stickerFilter;
      stickerFilterBtns.forEach((b) => b.classList.toggle('is-active', b === btn));
      stickerCells.forEach((cell) => {
        const visible = cat === 'all' || cell.dataset.cat === cat;
        cell.classList.toggle('is-hidden', !visible);
      });
    });
  });

  /* ------------------------------------------------------------------------
     4. QR Modal
     ------------------------------------------------------------------------ */
  const qrModal = document.getElementById('qr-modal');
  const openQrBtn = document.getElementById('open-qr-modal-btn');
  const closeQrBtn = document.getElementById('close-qr-modal-btn');

  function openQrModal() {
    qrModal.classList.add('is-open');
    qrModal.setAttribute('aria-hidden', 'false');
    closeQrBtn.focus();
  }

  function closeQrModal() {
    qrModal.classList.remove('is-open');
    qrModal.setAttribute('aria-hidden', 'true');
  }

  if (openQrBtn) openQrBtn.addEventListener('click', openQrModal);
  if (closeQrBtn) closeQrBtn.addEventListener('click', closeQrModal);
  if (qrModal) {
    qrModal.addEventListener('click', (e) => {
      if (e.target === qrModal) closeQrModal();
    });
  }
  document.addEventListener('keydown', (e) => {
    if (e.key === 'Escape' && qrModal && qrModal.classList.contains('is-open')) {
      closeQrModal();
    }
  });

  /* ------------------------------------------------------------------------
     5. Copy SHA-256 Checksum
     ------------------------------------------------------------------------ */
  const copyShaBtn = document.getElementById('copy-sha-btn');
  const sha256El = document.getElementById('sha256-value');

  if (copyShaBtn && sha256El) {
    copyShaBtn.addEventListener('click', async () => {
      const value = sha256El.textContent.trim();
      try {
        await navigator.clipboard.writeText(value);
        copyShaBtn.textContent = 'Kopyalandı';
        window.setTimeout(() => {
          copyShaBtn.textContent = 'Kopyala';
        }, 2000);
      } catch {
        const range = document.createRange();
        range.selectNodeContents(sha256El);
        const sel = window.getSelection();
        sel.removeAllRanges();
        sel.addRange(range);
        copyShaBtn.textContent = 'Seçildi';
        window.setTimeout(() => {
          copyShaBtn.textContent = 'Kopyala';
        }, 2000);
      }
    });
  }

  /* ------------------------------------------------------------------------
     6. Scroll Reveal Observer
     ------------------------------------------------------------------------ */
  const revealEls = document.querySelectorAll('.reveal');
  if ('IntersectionObserver' in window) {
    const observer = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add('is-visible');
            observer.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.12, rootMargin: '0px 0px -30px 0px' }
    );
    revealEls.forEach((el) => observer.observe(el));
  } else {
    revealEls.forEach((el) => el.classList.add('is-visible'));
  }

  /* ------------------------------------------------------------------------
     7. Live Sync Latest GitHub Release Metadata (Graceful Fallback to v1.0.0)
     ------------------------------------------------------------------------ */
  async function syncLatestRelease() {
    try {
      const res = await fetch('https://api.github.com/repos/TATLINR/keepsake/releases/latest', {
        headers: { Accept: 'application/vnd.github+json' },
      });
      if (!res.ok) return;
      const release = await res.json();
      const apkAsset = (release.assets || []).find((a) => /\.apk$/i.test(a.name));

      if (release.tag_name) {
        document.querySelectorAll('[data-release-version]').forEach((el) => {
          el.textContent = release.tag_name;
        });
      }

      if (apkAsset && apkAsset.size) {
        const mb = (apkAsset.size / (1024 * 1024)).toFixed(1) + ' MB';
        document.querySelectorAll('[data-release-size]').forEach((el) => {
          el.textContent = mb;
        });
      }

      if (apkAsset && apkAsset.browser_download_url) {
        ['nav-download-btn', 'primary-download-btn', 'footer-download-btn'].forEach((id) => {
          const link = document.getElementById(id);
          if (link) link.href = apkAsset.browser_download_url;
        });
      }

      if (apkAsset && apkAsset.digest && sha256El) {
        sha256El.textContent = apkAsset.digest.replace(/^sha256:/i, '');
      }

      if (release.published_at) {
        const formatted = new Intl.DateTimeFormat('tr-TR', {
          day: 'numeric',
          month: 'long',
          year: 'numeric',
        }).format(new Date(release.published_at));
        document.querySelectorAll('[data-release-date]').forEach((el) => {
          el.textContent = formatted;
        });
      }

      if (release.html_url) {
        const ghLink = document.getElementById('github-release-link');
        if (ghLink) ghLink.href = release.html_url;
      }
    } catch {
      // Static v1.0.0 values already rendered — silent fallback.
    }
  }

  syncLatestRelease();
})();
