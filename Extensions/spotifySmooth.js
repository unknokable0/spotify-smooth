/* ============================================================
   Spotify Smooth 0.1.0 — Extensions/spotifySmooth.js
   JS-слой управления единой системой анимаций (ТЗ раздел 3).

   Обязанности:
     1. Включение/выключение CSS-слоя (класс html.ss-on) и
        Reduced Motion (класс html.ss-rm), множитель скорости
        (--ss-speed).
     2. Переходы страниц: слушаем Spicetify.Platform.History и
        открываем короткое «окно входа» (html.ss-page-enter),
        в течение которого карточки и секции входят каскадом.
     3. Смена трека: по событию songchange помечаем блоки
        нижнего плеера классом ss-track-enter (плавная смена
        информации и обложки).
     4. Пульс кнопки Play/Pause по событию onplaypause.
     5. Настройки: Spicetify.ConfigMenu (если доступен) с
        резервным вариантом через PopupModal; сохранение в
        Spicetify.LocalStorage.

   Принципы: ни одного постоянного цикла/rAF-лупа; работа только
   по событиям; при отсутствии API — тихая безопасная остановка.
   Поддерживаемые события Spicetify (по докам): songchange,
   onplaypause, onprogress; ontrackchange используется как
   резервный канал, если реализован в установленной версии.
   ============================================================ */

(async () => {
    'use strict';

    // Защита от двойной загрузки (например, при повторном apply).
    if (window.__spotifySmoothLoaded) {
        return;
    }
    window.__spotifySmoothLoaded = true;

    const VERSION = '0.1.0';
    const LOG = '[SpotifySmooth]';
    const LS_KEY = 'spotify-smooth:settings';
    const LS_SEEN = 'spotify-smooth:greeted';

    const DEFAULTS = {
        master: true,          // мастер-переключатель системы
        reducedMotion: false,  // Reduced Motion (ТЗ раздел 4)
        navTransitions: true,  // переходы страниц (ТЗ 2.1)
        stagger: true,         // поэтапное появление карточек (ТЗ 2.2/2.4)
        trackSwap: true,       // плавная смена трека (ТЗ 2.3/2.7)
        speed: '1.0'           // множитель длительностей
    };

    const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
    const log = (...a) => console.info(LOG, ...a);
    const warn = (...a) => console.warn(LOG, ...a);

    // --- Ожидание Spicetify (до 10 секунд, потом тихий выход) ---
    let ready = false;
    for (let i = 0; i < 100; i++) {
        if (window.Spicetify && window.Spicetify.Player && window.Spicetify.Platform) {
            ready = true;
            break;
        }
        await sleep(100);
    }
    if (!ready || !window.Spicetify || !window.Spicetify.Player) {
        warn('Spicetify API недоступен — расширение остановлено (интерфейс остаётся оригинальным).');
        return;
    }

    const Spicetify = window.Spicetify;
    const root = document.documentElement;

    // --- Настройки ---
    function loadSettings() {
        try {
            const raw = Spicetify.LocalStorage.get(LS_KEY);
            if (raw) {
                return Object.assign({}, DEFAULTS, JSON.parse(raw));
            }
        } catch (e) {
            warn('Не удалось прочитать настройки:', e);
        }
        return Object.assign({}, DEFAULTS);
    }

    function saveSettings() {
        try {
            Spicetify.LocalStorage.set(LS_KEY, JSON.stringify(S));
        } catch (e) {
            warn('Не удалось сохранить настройки:', e);
        }
    }

    const S = loadSettings();

    function applySettings() {
        root.classList.toggle('ss-on', !!S.master);
        root.classList.toggle('ss-rm', !!S.reducedMotion);
        root.style.setProperty('--ss-speed', String(S.speed));
    }

    function setSetting(key, value) {
        S[key] = value;
        saveSettings();
        applySettings();
        log('Настройка', key, '=', value);
    }

    // ------------------------------------------------------------
    // Раздел 1 ТЗ: переходы страниц
    // ------------------------------------------------------------
    let enterTimer = null;

    const STAGGER_SELECTOR = [
        '.main-card-card',
        '.x-categoryCard-CategoryCard',
        '.main-shelf-shelf',
        '.main-nowPlayingView-section',
        '.main-yourLibraryX-listItem'
    ].join(', ');

    function tagStaggerTargets() {
        if (!S.stagger) {
            return;
        }
        const scope = document.querySelector('.main-view-container') || document;
        const nodes = scope.querySelectorAll(STAGGER_SELECTOR);
        if (!nodes.length) {
            return;
        }
        const MAX_INDEX = 6;      // каскад не длиннее ~210 мс
        const CAP = nodes.length > 200; // на очень длинных списках не тегируем
        if (CAP) {
            return;
        }
        nodes.forEach((node, i) => {
            node.style.setProperty('--ss-i', String(Math.min(i, MAX_INDEX)));
        });
    }

    function beginPageEnter() {
        if (!S.master || !S.navTransitions) {
            return;
        }
        root.classList.add('ss-page-enter');
        tagStaggerTargets();
        if (enterTimer) {
            clearTimeout(enterTimer);
        }
        // Окно входа закрывается: после этого класс не мешает
        // обычной работе, анимаций без событий не выполняется.
        enterTimer = setTimeout(() => root.classList.remove('ss-page-enter'), 800);
    }

    try {
        if (Spicetify.Platform && Spicetify.Platform.History && typeof Spicetify.Platform.History.listen === 'function') {
            Spicetify.Platform.History.listen(() => beginPageEnter());
            // Первый вход после загрузки клиента.
            setTimeout(beginPageEnter, 300);
            log('Навигационные переходы подключены.');
        } else {
            warn('Platform.History недоступен — переходы страниц отключены (безопасная деградация).');
        }
    } catch (e) {
        warn('Не удалось подписаться на History:', e);
    }

    // ------------------------------------------------------------
    // Разделы 2.3/2.7 ТЗ: смена трека и Now Playing
    // ------------------------------------------------------------
    let lastUri = null;

    const TRACK_INFO_TARGETS = [
        '[data-testid="now-playing-widget"] .main-trackInfo-container',
        '[data-testid="now-playing-widget"] .main-nowPlayingWidget-trackInfo',
        '[data-testid="now-playing-widget"] .main-coverSlotCollapsed-container',
        '[data-testid="now-playing-widget"] .main-nowPlayingWidget-coverArt'
    ].join(', ');

    function replayClass(selector, cls) {
        const nodes = document.querySelectorAll(selector);
        nodes.forEach((node) => {
            node.classList.remove(cls);
            // reflow, чтобы анимация гарантированно перезапустилась
            void node.offsetWidth;
            node.classList.add(cls);
        });
        return nodes.length;
    }

    function onSongChange(event) {
        if (!S.master || !S.trackSwap) {
            return;
        }
        const uri = (event && event.data && event.data.item && event.data.item.uri) ||
                    (Spicetify.Player.data && Spicetify.Player.data.item && Spicetify.Player.data.item.uri) ||
                    null;
        if (!uri || uri === lastUri) {
            return;
        }
        lastUri = uri;
        requestAnimationFrame(() => {
            const n = replayClass(TRACK_INFO_TARGETS, 'ss-track-enter');
            if (!n) {
                // Правая панель Now Playing, если нижнего плеера нет
                replayClass('.main-nowPlayingView-coverArt, .main-nowPlayingView-trackInfoContainer', 'ss-track-enter');
            }
        });
    }

    try {
        Spicetify.Player.addEventListener('songchange', onSongChange);
        log('Событие songchange подключено.');
    } catch (e) {
        warn('songchange недоступен:', e);
    }
    try {
        // Резервный канал для сборок, где есть ontrackchange.
        Spicetify.Player.addEventListener('ontrackchange', onSongChange);
    } catch (e) {
        // Отсутствие события — не ошибка: songchange является основным.
    }

    // ------------------------------------------------------------
    // Пульс Play/Pause (ТЗ 2.3: анимация Play/Pause)
    // ------------------------------------------------------------
    try {
        Spicetify.Player.addEventListener('onplaypause', () => {
            if (!S.master) {
                return;
            }
            const btn = document.querySelector('.main-playPauseButton-button');
            if (!btn) {
                return;
            }
            btn.classList.remove('ss-pulse');
            void btn.offsetWidth;
            btn.classList.add('ss-pulse');
        });
        log('Событие onplaypause подключено.');
    } catch (e) {
        warn('onplaypause недоступен:', e);
    }

    // ------------------------------------------------------------
    // Настройки (ТЗ 3/4: Reduced Motion, скорость, включение)
    // ------------------------------------------------------------
    function describeSettings() {
        return 'Анимации: ' + (S.master ? 'вкл' : 'выкл') +
            '; Reduced Motion: ' + (S.reducedMotion ? 'вкл' : 'выкл') +
            '; скорость: ' + S.speed;
    }

    // Резервный интерфейс настроек: PopupModal + делегирование.
    // Основной путь — Spicetify.ConfigMenu (см. ниже); его точная
    // сигнатура зависит от версии Spicetify, поэтому любой сбой
    // ведет к резервному варианту, а не к ошибке.
    function showSettingsModal() {
        if (!Spicetify.PopupModal || typeof Spicetify.PopupModal.display !== 'function') {
            Spicetify.showNotification(describeSettings());
            return;
        }
        const html =
            '<div style="display:flex;flex-direction:column;gap:12px;min-width:280px">' +
            '<label style="display:flex;justify-content:space-between;align-items:center;gap:16px">' +
            '<span>Анимации Spotify Smooth (мастер)</span>' +
            '<input type="checkbox" data-ss-key="master" ' + (S.master ? 'checked' : '') + '></label>' +
            '<label style="display:flex;justify-content:space-between;align-items:center;gap:16px">' +
            '<span>Reduced Motion (минимум движения)</span>' +
            '<input type="checkbox" data-ss-key="reducedMotion" ' + (S.reducedMotion ? 'checked' : '') + '></label>' +
            '<label style="display:flex;justify-content:space-between;align-items:center;gap:16px">' +
            '<span>Переходы страниц</span>' +
            '<input type="checkbox" data-ss-key="navTransitions" ' + (S.navTransitions ? 'checked' : '') + '></label>' +
            '<label style="display:flex;justify-content:space-between;align-items:center;gap:16px">' +
            '<span>Поэтапное появление карточек</span>' +
            '<input type="checkbox" data-ss-key="stagger" ' + (S.stagger ? 'checked' : '') + '></label>' +
            '<label style="display:flex;justify-content:space-between;align-items:center;gap:16px">' +
            '<span>Плавная смена трека в плеере</span>' +
            '<input type="checkbox" data-ss-key="trackSwap" ' + (S.trackSwap ? 'checked' : '') + '></label>' +
            '<label style="display:flex;justify-content:space-between;align-items:center;gap:16px">' +
            '<span>Скорость анимаций</span>' +
            '<select data-ss-key="speed">' +
            '<option value="0.75"' + (S.speed === '0.75' ? ' selected' : '') + '>Быстрее (0.75x)</option>' +
            '<option value="1.0"' + (S.speed === '1.0' ? ' selected' : '') + '>Обычная (1x)</option>' +
            '<option value="1.25"' + (S.speed === '1.25' ? ' selected' : '') + '>Медленнее (1.25x)</option>' +
            '</select></label>' +
            '<p style="opacity:.7;font-size:12px;margin:4px 0 0">Spotify Smooth ' + VERSION +
            '. Настройки сохраняются локально в клиенте.</p>' +
            '</div>';

        const react = Spicetify.React;
        const content = react.createElement('div', {
            dangerouslySetInnerHTML: { __html: html },
            onClick: (ev) => {
                const t = ev.target;
                const key = t && t.getAttribute && t.getAttribute('data-ss-key');
                if (!key) {
                    return;
                }
                if (t.type === 'checkbox') {
                    setSetting(key, t.checked);
                } else if (t.tagName === 'SELECT') {
                    setSetting(key, t.value);
                }
            }
        });

        Spicetify.PopupModal.display({
            title: 'Spotify Smooth',
            content: content
        });
    }

    // Основной путь: ConfigMenu (поддерживаем несколько известных
    // сигнатур; при неудаче включается PopupModal-вариант).
    let configMenuDone = false;
    try {
        const CM = Spicetify.ConfigMenu;
        if (CM && typeof CM.Option === 'function' && typeof CM.registerOption === 'function') {
            const opt = (label, key, type) => {
                if (type === 'speed') {
                    CM.registerOption(new CM.Option('select', label, S.speed, (v) => setSetting('speed', v)));
                } else {
                    CM.registerOption(new CM.Option('toggle', label, S[key], (v) => setSetting(key, v)));
                }
            };
            opt('Анимации Spotify Smooth', 'master');
            opt('Reduced Motion', 'reducedMotion');
            opt('Переходы страниц', 'navTransitions');
            opt('Поэтапное появление карточек', 'stagger');
            opt('Плавная смена трека', 'trackSwap');
            opt('Скорость анимаций', null, 'speed');
            configMenuDone = true;
            log('Настройки зарегистрированы в ConfigMenu.');
        }
    } catch (e) {
        warn('ConfigMenu недоступен, включается резервный вариант настроек:', e && e.message);
        configMenuDone = false;
    }

    if (!configMenuDone) {
        try {
            // Пункт в контекстном меню приложения — задокументированный API.
            new Spicetify.ContextMenu.Item(
                'Spotify Smooth: настройки',
                () => showSettingsModal(),
                () => true
            ).register();
            log('Настройки доступны через контекстное меню.');
        } catch (e) {
            warn('ContextMenu недоступен; настройки — только через PopupModal при вызове вручную.', e);
        }
    }

    // ------------------------------------------------------------
    // Применяем настройки и приветствуем пользователя
    // ------------------------------------------------------------
    applySettings();

    try {
        if (!Spicetify.LocalStorage.get(LS_SEEN)) {
            Spicetify.LocalStorage.set(LS_SEEN, '1');
            Spicetify.showNotification('Spotify Smooth ' + VERSION + ' активен: плавные анимации включены.');
        }
    } catch (e) {
        // Уведомление — необязательный элемент.
    }

    log('Инициализация завершена. Версия', VERSION + '.', describeSettings());

    // Отладочный хук для разработчиков/диагностики.
    window.SpotifySmooth = {
        version: VERSION,
        settings: S,
        set: setSetting,
        showSettings: showSettingsModal
    };
})();
