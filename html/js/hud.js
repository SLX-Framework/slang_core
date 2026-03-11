(function () {
    var $ = UI.$;
    var MAX_NOTIFICATIONS = 5;
    var announceTimer = null;
    var progressTimer = null;

    var NOTIFY_ICONS = {
        info: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg>',
        success: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M22 11.08V12a10 10 0 1 1-5.93-9.14"/><polyline points="22 4 12 14.01 9 11.01"/></svg>',
        error: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><circle cx="12" cy="12" r="10"/><line x1="15" y1="9" x2="9" y2="15"/><line x1="9" y1="9" x2="15" y2="15"/></svg>',
        warning: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/><line x1="12" y1="9" x2="12" y2="13"/><line x1="12" y1="17" x2="12.01" y2="17"/></svg>'
    };

    function setVoice(mode, talking) {
        var icon = $('#voice-icon');
        var bars = [$('#voice-bar-1'), $('#voice-bar-2'), $('#voice-bar-3')];
        bars.forEach(function (bar, i) {
            bar.classList.toggle('active', i < mode);
        });
        icon.classList.toggle('talking', talking);
        icon.classList.toggle('active', mode > 0);
    }

    function stripGtaColors(text) {
        return text.replace(/~[a-zA-Z]~/g, '');
    }

    function showNotification(message, type, duration) {
        type = type || 'info';
        duration = duration || 5000;
        message = stripGtaColors(message);
        var stack = $('#notification-stack');
        var items = stack.querySelectorAll('.notification-item');
        if (items.length >= MAX_NOTIFICATIONS) {
            removeNotification(items[0]);
        }
        var el = document.createElement('div');
        el.className = 'notification-item ' + type;
        el.style.setProperty('--notify-duration', duration + 'ms');
        el.innerHTML =
            '<div class="notification-icon">' + (NOTIFY_ICONS[type] || NOTIFY_ICONS.info) + '</div>' +
            '<span class="notification-text">' + UI.escapeHtml(message) + '</span>';
        stack.appendChild(el);
        requestAnimationFrame(function () {
            requestAnimationFrame(function () {
                el.classList.add('show');
            });
        });
        setTimeout(function () { removeNotification(el); }, duration);
    }

    function removeNotification(el) {
        if (!el || !el.parentNode) return;
        el.classList.remove('show');
        el.classList.add('hide');
        setTimeout(function () {
            if (el.parentNode) el.parentNode.removeChild(el);
        }, 350);
    }

    function showAnnounce(message, duration) {
        duration = duration || 8000;
        var wrapper = $('#announce-wrapper');
        var text = $('#announce-text');
        if (announceTimer) { clearTimeout(announceTimer); announceTimer = null; }
        wrapper.classList.remove('hiding');
        text.textContent = message;
        wrapper.classList.add('show');
        announceTimer = setTimeout(function () {
            wrapper.classList.add('hiding');
            setTimeout(function () { wrapper.classList.remove('show', 'hiding'); }, 500);
            announceTimer = null;
        }, duration);
    }

    function startProgressbar(message, duration) {
        var wrapper = $('#progressbar-wrapper');
        var label = $('#progressbar-label');
        var fill = $('#progressbar-fill');
        if (progressTimer) { clearTimeout(progressTimer); progressTimer = null; }
        label.textContent = message || '';
        fill.style.transition = 'none';
        fill.style.width = '0%';
        wrapper.classList.add('show');
        requestAnimationFrame(function () {
            requestAnimationFrame(function () {
                fill.style.transition = 'width ' + duration + 'ms linear';
                fill.style.width = '100%';
            });
        });
        progressTimer = setTimeout(function () {
            wrapper.classList.remove('show');
            fill.style.transition = 'none';
            fill.style.width = '0%';
            progressTimer = null;
            fetch('https://slang_core/progressbarComplete', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ completed: true })
            }).catch(function () {});
        }, duration);
    }

    var CROSSHAIR_SVG = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"><circle cx="12" cy="12" r="6"/><line x1="12" y1="2" x2="12" y2="6"/><line x1="12" y1="18" x2="12" y2="22"/><line x1="2" y1="12" x2="6" y2="12"/><line x1="18" y1="12" x2="22" y2="12"/></svg>';
    var MAX_KILLFEED = 5;
    var KILLFEED_DURATION = 7200;

    function showKillfeed(killer, victim, streak, weapon) {
        var container = $('#killfeed-container');
        if (!container) return;

        var el = document.createElement('div');
        el.className = killer ? 'killfeed-item' : 'killfeed-item suicide';

        var streakHtml = '';
        if (streak && streak >= 2) {
            var hot = streak >= 3 ? ' hot' : '';
            var fire = streak >= 3 ? '\uD83D\uDD25' : '';
            streakHtml = '<span class="kill-streak' + hot + '">x' + streak + fire + '</span>';
        }

        var weaponHtml = '';
        if (weapon && killer) {
            weaponHtml = '<span class="kill-weapon">' + UI.escapeHtml(weapon) + '</span>';
        }

        if (killer) {
            el.innerHTML =
                '<span class="kill-left">' + UI.escapeHtml(killer) + '</span>' +
                '<span class="kill-icon">' + CROSSHAIR_SVG + '</span>' +
                weaponHtml +
                '<span class="kill-icon">' + CROSSHAIR_SVG + '</span>' +
                '<span class="kill-right">' + UI.escapeHtml(victim) + '</span>' +
                streakHtml;
        } else {
            el.innerHTML =
                '<span class="kill-right">' + UI.escapeHtml(victim) + '</span>' +
                '<span class="kill-icon">' + CROSSHAIR_SVG + '</span>' +
                '<span class="kill-right suicide-label">selbst</span>';
        }

        container.appendChild(el);
        requestAnimationFrame(function () {
            requestAnimationFrame(function () { el.classList.add('show'); });
        });

        setTimeout(function () {
            el.classList.remove('show');
            el.classList.add('hide');
            setTimeout(function () {
                if (el.parentNode) el.parentNode.removeChild(el);
            }, 500);
        }, KILLFEED_DURATION);

        while (container.childElementCount > MAX_KILLFEED) {
            container.removeChild(container.firstElementChild);
        }
    }

    function cancelProgressbar() {
        var wrapper = $('#progressbar-wrapper');
        var fill = $('#progressbar-fill');
        if (progressTimer) { clearTimeout(progressTimer); progressTimer = null; }
        wrapper.classList.remove('show');
        fill.style.transition = 'none';
        fill.style.width = '0%';
        fetch('https://slang_core/progressbarComplete', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ completed: false })
        }).catch(function () {});
    }

    window.HUD = {
        handle: function (data) {
            switch (data.action) {
                case 'initHud':
                    document.body.style.opacity = '1';
                    $('#player-id').textContent = data.id;
                    $('#player-money').textContent = UI.formatMoney(data.money);
                    $('#player-count').textContent = data.players;
                    $('#player-job').textContent = data.job;
                    $('#player-jobgrade').textContent = data.jobgrade;
                    $('#player-kills').textContent = data.kills;
                    $('#player-deaths').textContent = data.deaths;
                    setVoice(data.voiceMode, data.talking);
                    return true;
                case 'updateMoney':
                    var moneyEl = $('#player-money');
                    moneyEl.textContent = UI.formatMoney(data.money);
                    moneyEl.classList.add('flash');
                    setTimeout(function () { moneyEl.classList.remove('flash'); }, 600);
                    return true;
                case 'updateJob':
                    $('#player-job').textContent = data.job;
                    $('#player-jobgrade').textContent = data.jobgrade;
                    return true;
                case 'updateVoice':
                    setVoice(data.voiceMode, data.talking);
                    return true;
                case 'updatePlayers':
                    $('#player-count').textContent = data.players;
                    return true;
                case 'updateStats':
                    $('#player-kills').textContent = data.kills;
                    $('#player-deaths').textContent = data.deaths;
                    return true;
                case 'showNotification':
                    showNotification(data.message, data.type, data.duration);
                    return true;
                case 'showAnnounce':
                    showAnnounce(data.message, data.duration);
                    return true;
                case 'startProgressbar':
                    startProgressbar(data.message, data.duration);
                    return true;
                case 'cancelProgressbar':
                    cancelProgressbar();
                    return true;
                case 'showKillfeed':
                    showKillfeed(data.killer || null, data.victim || 'Unknown', data.streak || 0, data.weapon || null);
                    return true;
                case 'requestWorldSettings':
                    var ws = {};
                    try { ws = JSON.parse(localStorage.getItem('slangSettings') || '{}'); } catch (e) {}
                    fetch('https://slang_core/applyWorldSettings', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({
                            weather: ws.weather || 'CLEAR',
                            hour: ws.timehour !== undefined ? ws.timehour : 12,
                            minute: ws.timeminute !== undefined ? ws.timeminute : 0,
                        })
                    }).catch(function () {});
                    return true;
                case 'setDiscordAvatar':
                    var img  = $('#menu-player-avatar-img');
                    var icon = $('#menu-player-avatar-icon');
                    if (data.avatarUrl && img && icon) {
                        img.src = data.avatarUrl;
                        img.style.display = 'block';
                        icon.style.display = 'none';
                    }
                    return true;
                default:
                    return false;
            }
        }
    };
})();
