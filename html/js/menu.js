(function () {
    var $ = UI.$;
    var overlay     = null;
    var grid        = null;
    var shopGrid    = null;
    var currentSpawns = [];
    var currentMoney  = 0;
    var ownedWeapons  = [];
    var preferredSpawnId = localStorage.getItem('slang_preferredSpawn') || null;

    var TAB_TITLES = {
        spawn:       'SPAWN SELECTOR',
        shop:        'SHOP',
        squads:      'SQUADS',
        ffa:         'FREE FOR ALL',
        leaderboard: 'LEADERBOARD',
        eventsystem: 'EVENTSYSTEM',
        settings:    'SETTINGS',
    };

    var WEATHER_OPTIONS = [
        'CLEAR', 'EXTRASUNNY', 'CLOUDS', 'OVERCAST', 'RAIN', 'THUNDER',
        'CLEARING', 'FOGGY', 'SMOG', 'SNOW', 'BLIZZARD', 'SNOWLIGHT', 'XMAS'
    ];

    var SETTINGS_DEF = [
        {
            group: 'HUD',
            items: [
                { key: 'killfeed',     label: 'Kill Feed',    desc: 'Kills in der Nähe anzeigen',   type: 'toggle', default: true },
                { key: 'voicebar',     label: 'Voice Bar',    desc: 'Sprachbereich anzeigen',        type: 'toggle', default: true },
                { key: 'hudmoney',     label: 'Money anzeigen', desc: 'Geld in der HUD anzeigen',   type: 'toggle', default: true },
            ],
        },
        {
            group: 'DARSTELLUNG',
            items: [
                { key: 'hudopacity', label: 'HUD Helligkeit', desc: '40% – 100%', type: 'range', min: 40, max: 100, default: 100 },
            ],
        },
        {
            group: 'WELT',
            items: [
                { key: 'weather',    label: 'Wetter',              desc: 'Lokales Wetter einstellen',    type: 'select', options: WEATHER_OPTIONS, default: 'CLEAR' },
                { key: 'timehour',   label: 'Uhrzeit (Stunde)',    desc: '0 – 23',                       type: 'range', min: 0, max: 23, default: 12 },
                { key: 'timeminute', label: 'Uhrzeit (Minute)',    desc: '0 – 59',                       type: 'range', min: 0, max: 59, default: 0 },
            ],
        },
    ];

    function loadSettings() {
        var saved = {};
        try { saved = JSON.parse(localStorage.getItem('slangSettings') || '{}'); } catch (e) {}
        var result = {};
        SETTINGS_DEF.forEach(function (group) {
            group.items.forEach(function (item) {
                result[item.key] = saved[item.key] !== undefined ? saved[item.key] : item.default;
            });
        });
        return result;
    }

    var WORLD_KEYS = { weather: true, timehour: true, timeminute: true };

    function saveSetting(key, value) {
        var saved = {};
        try { saved = JSON.parse(localStorage.getItem('slangSettings') || '{}'); } catch (e) {}
        saved[key] = value;
        localStorage.setItem('slangSettings', JSON.stringify(saved));
        applySettings(saved);

        if (WORLD_KEYS[key]) {
            var s = loadSettings();
            fetch('https://slang_core/applyWorldSettings', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({
                    weather: s.weather || 'CLEAR',
                    hour: s.timehour !== undefined ? s.timehour : 12,
                    minute: s.timeminute !== undefined ? s.timeminute : 0,
                })
            }).catch(function () {});
        }
    }

    function applySettings(settings) {
        var s = settings || loadSettings();
        var hud = document.getElementById('hud-container');
        if (hud) hud.style.opacity = ((s.hudopacity || 100) / 100).toString();
        var kf = document.getElementById('killfeed-container');
        if (kf) kf.style.display = (s.killfeed === false) ? 'none' : '';
        var vb = document.querySelector('.hud-voice-container');
        if (vb) vb.style.display = (s.voicebar === false) ? 'none' : '';
        var moneyEl = document.querySelector('.hud-info-item:last-child');
        if (moneyEl) moneyEl.style.display = (s.hudmoney === false) ? 'none' : '';
    }

    function init() {
        overlay  = $('#menu-overlay');
        grid     = $('#menu-spawn-grid');
        shopGrid = $('#menu-shop-grid');

        $('#menu-close-btn').addEventListener('click', function () { closeMenu(); });

        document.addEventListener('keydown', function (e) {
            if (e.key === 'Escape' && overlay.classList.contains('visible')) closeMenu();
        });

        document.querySelectorAll('.menu-nav-item:not(.disabled)').forEach(function (btn) {
            btn.addEventListener('click', function () {
                switchTab(btn.dataset.tab);
            });
        });

        renderSettings();
        applySettings();
    }

    function switchTab(tab) {
        if (!TAB_TITLES[tab]) return;

        document.querySelectorAll('.menu-nav-item').forEach(function (b) {
            b.classList.toggle('active', b.dataset.tab === tab);
        });

        document.querySelectorAll('.menu-panel').forEach(function (p) {
            p.style.display = 'none';
        });

        var panel = document.getElementById('panel-' + tab);
        if (panel) panel.style.display = 'flex';

        var title = document.getElementById('menu-content-title');
        if (title) title.textContent = TAB_TITLES[tab];

        if (tab === 'leaderboard') {
            fetch('https://slang_core/requestLeaderboard', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({})
            }).catch(function () {});
        }

        if (tab === 'squads') {
            fetch('https://slang_core/requestSquadList', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({})
            }).catch(function () {});
        }

        if (tab === 'ffa') {
            fetch('https://slang_core/requestFFACounts', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({})
            }).catch(function () {});
            renderFFAMaps(ffaMaps, ffaCounts, currentFFAMap);
        }
    }

    function openMenu(data) {
        if (!overlay) init();

        $('#menu-player-name').textContent = data.playerName  || 'Spieler';
        $('#menu-player-group').textContent = data.playerGroup || 'User';

        currentMoney = data.money || 0;
        updateShopBalance(currentMoney);

        currentSpawns = data.spawnPoints || [];
        if (data.preferredSpawnId) {
            preferredSpawnId = data.preferredSpawnId;
            localStorage.setItem('slang_preferredSpawn', preferredSpawnId);
        }
        if (arenaIsActive) {
            var hasArenaSpawn = false;
            currentSpawns.forEach(function (s) { if (s.id === 'event_arena') hasArenaSpawn = true; });
            if (!hasArenaSpawn) {
                currentSpawns.push({ id: 'event_arena', name: 'EVENT', image: '', locked: false, playerCount: 0 });
            }
        }
        renderSpawnCards(currentSpawns);

        ownedWeapons = (data.ownedWeapons || []).map(function (w) { return w.toUpperCase(); });
        if (data.shopItems) renderShopItems(data.shopItems);

        if (data.ffaMaps) ffaMaps = data.ffaMaps;

        var eventsNav = document.getElementById('nav-eventsystem');
        if (eventsNav) {
            var gn = data.groupName || 'user';
            eventsNav.style.display = (gn === 'admin' || gn === 'superadmin') ? '' : 'none';
        }

        overlay.style.display = 'flex';
        requestAnimationFrame(function () {
            overlay.classList.add('visible');
        });
    }

    function closeMenu() {
        overlay.classList.remove('visible');
        setTimeout(function () { overlay.style.display = 'none'; }, 350);

        fetch('https://slang_core/closeMenu', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        }).catch(function () {});
    }

    function updateShopBalance(money) {
        var el = $('#menu-shop-balance');
        if (!el) return;
        el.textContent = UI.formatMoney(money);
        el.classList.remove('updated');
        void el.offsetWidth;
        el.classList.add('updated');
    }

    /* ── Spawn cards ─────────────────────────────────────────── */

    function renderSpawnCards(spawns) {
        grid.innerHTML = '';
        spawns.forEach(function (spawn) {
            var card = document.createElement('div');
            var isPreferred = (preferredSpawnId && spawn.id === preferredSpawnId && !spawn.locked);
            card.className = 'spawn-card' + (spawn.locked ? ' locked' : '') + (isPreferred ? ' preferred' : '');
            card.dataset.spawnId = spawn.id;

            var imgSrc = spawn.image ? (spawn.image.indexOf('http') === 0 ? spawn.image : 'img/' + spawn.image) : '';
            var bgStyle = imgSrc ? 'background: url(\'' + imgSrc + '\') center/cover no-repeat;' : '';

            card.innerHTML =
                '<div class="spawn-card-bg" style="' + bgStyle + '"></div>' +
                '<div class="spawn-card-gradient"></div>' +
                '<div class="spawn-card-accent"></div>' +
                '<div class="spawn-card-lock">' +
                    '<svg viewBox="0 0 24 24" fill="currentColor"><path d="M18 8h-1V6c0-2.76-2.24-5-5-5S7 3.24 7 6v2H6c-1.1 0-2 .9-2 2v10c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V10c0-1.1-.9-2-2-2zM12 17c-1.1 0-2-.9-2-2s.9-2 2-2 2 .9 2 2-.9 2-2 2zm3.1-9H8.9V6c0-1.71 1.39-3.1 3.1-3.1s3.1 1.39 3.1 3.1v2z"/></svg>' +
                    '<span>GESPERRT</span>' +
                '</div>' +
                '<div class="spawn-card-info">' +
                    '<span class="spawn-card-name">' + UI.escapeHtml(spawn.name) + '</span>' +
                    '<span class="spawn-card-players">' + (spawn.playerCount || 0) + ' SPIELER</span>' +
                '</div>';

            if (!spawn.locked) {
                card.addEventListener('click', function () { selectSpawn(spawn.id); });
            }

            grid.appendChild(card);
        });
    }

    function selectSpawn(spawnId) {
        if (spawnId !== 'event_arena') {
            preferredSpawnId = spawnId;
            localStorage.setItem('slang_preferredSpawn', spawnId);
        }
        fetch('https://slang_core/spawnSelected', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ spawnId: spawnId })
        }).catch(function () {});
        closeMenu();
    }

    /* ── Shop ────────────────────────────────────────────────── */

    function renderShopItems(items) {
        shopGrid.innerHTML = '';

        items.forEach(function (item) {
            var isOwned = ownedWeapons.indexOf(item.id.toUpperCase()) !== -1;
            var card = document.createElement('div');
            card.className = 'shop-card' + (isOwned ? ' owned' : '');
            card.dataset.itemId = item.id;
            var weaponId = item.id.toUpperCase();
            var imgUrl = 'https://bloodline.cc/img/Items/' + weaponId + '.png';
            card.innerHTML =
                '<div class="shop-card-icon"><img src="' + imgUrl + '" alt="' + UI.escapeHtml(item.name) + '" onerror="this.style.display=\'none\'"></div>' +
                '<span class="shop-card-name">' + UI.escapeHtml(item.name) + '</span>' +
                '<span class="shop-card-price">' + UI.formatMoney(item.price) + '</span>' +
                '<button class="shop-card-buy"' + (isOwned ? ' disabled' : '') + '>' + (isOwned ? 'VORHANDEN' : 'KAUFEN') + '</button>';

            if (!isOwned) {
                card.querySelector('.shop-card-buy').addEventListener('click', function () {
                    purchaseItem(item.id);
                });
            }

            shopGrid.appendChild(card);
        });
    }

    function purchaseItem(itemId) {
        fetch('https://slang_core/purchaseItem', {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ itemId: itemId })
        }).catch(function () {});
    }

    /* ── Settings ────────────────────────────────────────────── */

    function renderSettings() {
        var container = document.getElementById('menu-settings-list');
        if (!container) return;
        var settings = loadSettings();
        container.innerHTML = '';

        SETTINGS_DEF.forEach(function (group) {
            var groupLabel = document.createElement('div');
            groupLabel.className = 'settings-group-label';
            groupLabel.textContent = group.group;
            container.appendChild(groupLabel);

            group.items.forEach(function (item) {
                var row = document.createElement('div');
                row.className = 'settings-row';

                var leftHtml =
                    '<div class="settings-row-left">' +
                        '<span class="settings-row-label">' + UI.escapeHtml(item.label) + '</span>' +
                        '<span class="settings-row-desc">' + UI.escapeHtml(item.desc) + '</span>' +
                    '</div>';

                if (item.type === 'toggle') {
                    var checked = settings[item.key] !== false ? 'checked' : '';
                    row.innerHTML = leftHtml +
                        '<label class="settings-toggle">' +
                            '<input type="checkbox" ' + checked + ' data-key="' + item.key + '">' +
                            '<span class="settings-toggle-track"></span>' +
                        '</label>';
                    row.querySelector('input[type="checkbox"]').addEventListener('change', function (e) {
                        saveSetting(item.key, e.target.checked);
                    });
                } else if (item.type === 'range') {
                    var val = settings[item.key] !== undefined ? settings[item.key] : item.default;
                    var suffix = (item.key === 'hudopacity') ? '%' : '';
                    row.innerHTML = leftHtml +
                        '<div class="settings-slider">' +
                            '<span class="settings-slider-value" id="sv-' + item.key + '">' + val + suffix + '</span>' +
                            '<input type="range" class="settings-range" ' +
                                'min="' + item.min + '" max="' + item.max + '" value="' + val + '" ' +
                                'data-key="' + item.key + '">' +
                        '</div>';
                    row.querySelector('input[type="range"]').addEventListener('input', function (e) {
                        var v = parseInt(e.target.value);
                        document.getElementById('sv-' + item.key).textContent = v + suffix;
                        saveSetting(item.key, v);
                    });
                } else if (item.type === 'select') {
                    var curVal = settings[item.key] !== undefined ? settings[item.key] : item.default;
                    var optionsHtml = '';
                    item.options.forEach(function (opt) {
                        var selected = (opt === curVal) ? ' selected' : '';
                        optionsHtml += '<option value="' + opt + '"' + selected + '>' + opt + '</option>';
                    });
                    row.innerHTML = leftHtml +
                        '<select class="settings-select" data-key="' + item.key + '">' +
                            optionsHtml +
                        '</select>';
                    row.querySelector('.settings-select').addEventListener('change', function (e) {
                        saveSetting(item.key, e.target.value);
                    });
                }

                container.appendChild(row);
            });
        });
    }

    /* ── Leaderboard ────────────────────────────────────────── */

    var leaderboardData = [];

    function renderLeaderboard(data) {
        leaderboardData = data || [];
        var table = document.getElementById('leaderboard-table');
        if (!table) return;
        table.innerHTML = '';

        leaderboardData.forEach(function (entry, i) {
            var rank = i + 1;
            var row = document.createElement('div');
            row.className = 'leaderboard-row';
            if (rank === 1) row.classList.add('rank-gold');
            else if (rank === 2) row.classList.add('rank-silver');
            else if (rank === 3) row.classList.add('rank-bronze');

            var playtimeStr = entry.playtime >= 60
                ? Math.floor(entry.playtime / 60) + 'h ' + (entry.playtime % 60) + 'm'
                : entry.playtime + 'm';

            row.innerHTML =
                '<span class="lb-col lb-rank">' + rank + '</span>' +
                '<span class="lb-col lb-name">' + UI.escapeHtml(entry.name) + '</span>' +
                '<span class="lb-col lb-stat">' + entry.kills + '</span>' +
                '<span class="lb-col lb-stat">' + entry.deaths + '</span>' +
                '<span class="lb-col lb-stat">' + entry.kd + '</span>' +
                '<span class="lb-col lb-stat">' + entry.xp + '</span>' +
                '<span class="lb-col lb-stat">' + playtimeStr + '</span>';

            row.dataset.name = (entry.name || '').toLowerCase();
            table.appendChild(row);
        });
    }

    function filterLeaderboard(query) {
        var table = document.getElementById('leaderboard-table');
        if (!table) return;
        var q = query.toLowerCase();
        table.querySelectorAll('.leaderboard-row').forEach(function (row) {
            row.style.display = (!q || row.dataset.name.indexOf(q) !== -1) ? '' : 'none';
        });
    }

    (function () {
        document.addEventListener('DOMContentLoaded', function () {
            var input = document.getElementById('leaderboard-search-input');
            if (input) {
                input.addEventListener('input', function () {
                    filterLeaderboard(input.value);
                });
            }
        });
    })();

    /* ── Squads ──────────────────────────────────────────────── */

    var currentSquadMembers = [];
    var isInSquad = false;
    var isSquadOwner = false;

    function renderSquadList(squads) {
        var list = document.getElementById('squad-list');
        var membersPanel = document.getElementById('squad-members-panel');
        if (!list) return;

        closeSquadCreateOverlay();

        if (isInSquad && membersPanel) {
            list.style.display = 'none';
            var createBtn = document.getElementById('squad-create-btn');
            if (createBtn) createBtn.style.display = 'none';
            membersPanel.style.display = 'flex';
            return;
        }

        if (membersPanel) membersPanel.style.display = 'none';
        list.style.display = '';
        var createBtn2 = document.getElementById('squad-create-btn');
        if (createBtn2) createBtn2.style.display = '';

        list.innerHTML = '';
        if (!squads || squads.length === 0) {
            list.innerHTML = '<div class="squad-empty">Keine Squads verfügbar</div>';
            return;
        }

        squads.forEach(function (squad) {
            var card = document.createElement('div');
            card.className = 'squad-card';
            card.innerHTML =
                '<div class="squad-card-info">' +
                    '<span class="squad-card-name">' + UI.escapeHtml(squad.name) + '</span>' +
                    '<span class="squad-card-count">' + squad.memberCount + ' / 4</span>' +
                '</div>' +
                '<div class="squad-card-actions">' +
                    (squad.hasPassword ? '<span class="squad-lock-icon"><svg viewBox="0 0 24 24" fill="currentColor" width="12" height="12"><path d="M18 8h-1V6c0-2.76-2.24-5-5-5S7 3.24 7 6v2H6c-1.1 0-2 .9-2 2v10c0 1.1.9 2 2 2h12c1.1 0 2-.9 2-2V10c0-1.1-.9-2-2-2zM12 17c-1.1 0-2-.9-2-2s.9-2 2-2 2 .9 2 2-.9 2-2 2zm3.1-9H8.9V6c0-1.71 1.39-3.1 3.1-3.1s3.1 1.39 3.1 3.1v2z"/></svg></span>' : '') +
                    '<button class="squad-join-btn" data-squad-id="' + squad.id + '" data-has-pw="' + (squad.hasPassword ? '1' : '0') + '">BEITRETEN</button>' +
                '</div>';

            card.querySelector('.squad-join-btn').addEventListener('click', function () {
                var btn = this;
                var squadId = parseInt(btn.dataset.squadId);
                if (btn.dataset.hasPw === '1') {
                    showSquadPasswordModal(squadId);
                } else {
                    fetch('https://slang_core/joinSquad', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({ squadId: squadId })
                    }).catch(function () {});
                }
            });

            list.appendChild(card);
        });
    }

    function renderSquadMembers(members, owner) {
        isInSquad = true;
        isSquadOwner = owner;
        currentSquadMembers = members || [];

        var membersList = document.getElementById('squad-members-list');
        if (membersList) {
            membersList.innerHTML = '';
            members.forEach(function (m) {
                var el = document.createElement('div');
                el.className = 'squad-member-row';
                el.innerHTML =
                    '<span class="squad-member-name">' + UI.escapeHtml(m.name) + '</span>' +
                    (m.isOwner ? '<span class="squad-member-badge">LEADER</span>' : '') +
                    (owner && !m.isOwner ? '<button class="squad-kick-btn" data-src="' + m.src + '">KICK</button>' : '');

                var kickBtn = el.querySelector('.squad-kick-btn');
                if (kickBtn) {
                    kickBtn.addEventListener('click', function () {
                        fetch('https://slang_core/kickFromSquad', {
                            method: 'POST',
                            headers: { 'Content-Type': 'application/json' },
                            body: JSON.stringify({ targetSrc: parseInt(this.dataset.src) })
                        }).catch(function () {});
                    });
                }

                membersList.appendChild(el);
            });
        }

        var list = document.getElementById('squad-list');
        var membersPanel = document.getElementById('squad-members-panel');
        var createBtn = document.getElementById('squad-create-btn');
        closeSquadCreateOverlay();
        if (list) list.style.display = 'none';
        if (createBtn) createBtn.style.display = 'none';
        if (membersPanel) membersPanel.style.display = 'flex';
    }

    function clearSquadState() {
        isInSquad = false;
        isSquadOwner = false;
        currentSquadMembers = [];

        var membersPanel = document.getElementById('squad-members-panel');
        if (membersPanel) membersPanel.style.display = 'none';
        var list = document.getElementById('squad-list');
        if (list) list.style.display = '';
        var createBtn = document.getElementById('squad-create-btn');
        if (createBtn) createBtn.style.display = '';
    }

    function showSquadPasswordModal(squadId) {
        var existing = document.getElementById('squad-pw-modal');
        if (existing) existing.remove();

        var modal = document.createElement('div');
        modal.id = 'squad-pw-modal';
        modal.className = 'squad-password-modal';
        modal.innerHTML =
            '<div class="squad-pw-modal-content">' +
                '<span class="squad-pw-modal-title">PASSWORT EINGEBEN</span>' +
                '<input type="password" id="squad-pw-modal-input" placeholder="Passwort...">' +
                '<div class="squad-pw-modal-actions">' +
                    '<button id="squad-pw-modal-cancel">ABBRECHEN</button>' +
                    '<button id="squad-pw-modal-submit">BEITRETEN</button>' +
                '</div>' +
            '</div>';

        document.body.appendChild(modal);

        document.getElementById('squad-pw-modal-cancel').addEventListener('click', function () { modal.remove(); });
        document.getElementById('squad-pw-modal-submit').addEventListener('click', function () {
            var pw = document.getElementById('squad-pw-modal-input').value;
            fetch('https://slang_core/joinSquad', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({ squadId: squadId, password: pw })
            }).catch(function () {});
            modal.remove();
        });
    }

    function updateSquadOverlay(members) {
        var overlay = document.getElementById('squad-overlay');
        var list = document.getElementById('squad-overlay-list');
        if (!overlay || !list) return;

        if (!members || members.length === 0) {
            overlay.style.display = 'none';
            return;
        }

        overlay.style.display = '';
        list.innerHTML = '';
        members.forEach(function (m) {
            var el = document.createElement('div');
            el.className = 'squad-overlay-member';
            el.innerHTML =
                '<span class="squad-overlay-dot"></span>' +
                '<span class="squad-overlay-name">' + UI.escapeHtml(m.name) + '</span>';
            list.appendChild(el);
        });
    }

    function closeSquadCreateOverlay() {
        var overlay = document.getElementById('squad-create-overlay');
        if (overlay) overlay.classList.remove('visible');
        var nameInput = document.getElementById('squad-name-input');
        var pwInput = document.getElementById('squad-pw-input');
        if (nameInput) nameInput.value = '';
        if (pwInput) pwInput.value = '';
    }

    (function () {
        document.addEventListener('DOMContentLoaded', function () {
            var createBtn = document.getElementById('squad-create-btn');
            var createOverlay = document.getElementById('squad-create-overlay');
            var submitBtn = document.getElementById('squad-submit-btn');
            var cancelBtn = document.getElementById('squad-cancel-btn');
            var leaveBtn = document.getElementById('squad-leave-btn');

            if (createBtn && createOverlay) {
                createBtn.addEventListener('click', function () {
                    createOverlay.classList.add('visible');
                });
            }

            if (cancelBtn) {
                cancelBtn.addEventListener('click', function () {
                    closeSquadCreateOverlay();
                });
            }

            if (submitBtn) {
                submitBtn.addEventListener('click', function () {
                    var nameInput = document.getElementById('squad-name-input');
                    var pwInput = document.getElementById('squad-pw-input');
                    var name = nameInput ? nameInput.value.trim() : '';
                    var pw = pwInput ? pwInput.value.trim() : '';
                    if (!name) return;

                    fetch('https://slang_core/createSquad', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({ name: name, password: pw || null })
                    }).catch(function () {});

                    closeSquadCreateOverlay();
                });
            }

            if (leaveBtn) {
                leaveBtn.addEventListener('click', function () {
                    fetch('https://slang_core/leaveSquad', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({})
                    }).catch(function () {});
                });
            }
        });
    })();

    /* ── FFA ────────────────────────────────────────────────── */

    var ffaMaps = [];
    var ffaCounts = {};
    var currentFFAMap = null;

    function renderFFAMaps(maps, counts, activeMap) {
        var grid = document.getElementById('ffa-grid');
        var status = document.getElementById('ffa-status');
        var currentMapEl = document.getElementById('ffa-current-map');
        if (!grid) return;

        if (activeMap && currentMapEl) {
            status.style.display = '';
            var mapName = activeMap;
            maps.forEach(function (m) { if (m.id === activeMap) mapName = m.name; });
            currentMapEl.textContent = mapName;
        } else if (status) {
            status.style.display = 'none';
        }

        grid.innerHTML = '';
        maps.forEach(function (map) {
            var card = document.createElement('div');
            card.className = 'ffa-card' + (activeMap === map.id ? ' active' : '');
            var imgSrc = map.image ? (map.image.indexOf('http') === 0 ? map.image : 'img/' + map.image) : '';
            var bgStyle = imgSrc ? 'background: url(\'' + imgSrc + '\') center/cover no-repeat;' : '';
            var playerCount = counts[map.id] || 0;
            var btnLabel = activeMap === map.id ? 'AKTIV' : 'BEITRETEN';

            card.innerHTML =
                '<div class="ffa-card-bg" style="' + bgStyle + '"></div>' +
                '<div class="ffa-card-gradient"></div>' +
                '<div class="ffa-card-info">' +
                    '<span class="ffa-card-name">' + UI.escapeHtml(map.name) + '</span>' +
                    '<div class="ffa-card-bottom">' +
                        '<span class="ffa-card-players">' + playerCount + ' SPIELER</span>' +
                    '</div>' +
                '</div>';

            if (activeMap !== map.id) {
                card.addEventListener('click', function () {
                    fetch('https://slang_core/joinFFA', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({ mapId: map.id })
                    }).catch(function () {});
                });
            }

            grid.appendChild(card);
        });
    }

    (function () {
        document.addEventListener('DOMContentLoaded', function () {
            var leaveBtn = document.getElementById('ffa-leave-btn');
            if (leaveBtn) {
                leaveBtn.addEventListener('click', function () {
                    fetch('https://slang_core/leaveFFA', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({})
                    }).catch(function () {});
                });
            }
        });
    })();

    /* ── Event System ───────────────────────────────────────── */

    var lootdropIsActive = false;
    var arenaIsActive = false;
    var arenaSelectedFighters = [];
    var lootdropWeapons = [];

    (function () {
        document.addEventListener('DOMContentLoaded', function () {
            document.querySelectorAll('.event-tab').forEach(function (tab) {
                tab.addEventListener('click', function () {
                    document.querySelectorAll('.event-tab').forEach(function (t) { t.classList.remove('active'); });
                    tab.classList.add('active');
                    document.querySelectorAll('.event-section').forEach(function (s) { s.style.display = 'none'; });
                    var target = document.getElementById('event-' + tab.dataset.eventType);
                    if (target) target.style.display = '';
                });
            });

            var rewardTypeSelect = document.getElementById('lootdrop-reward-type');
            var moneyRow = document.getElementById('lootdrop-money-row');
            var weaponRow = document.getElementById('lootdrop-weapon-row');
            if (rewardTypeSelect) {
                rewardTypeSelect.addEventListener('change', function () {
                    if (this.value === 'money') {
                        if (moneyRow) moneyRow.style.display = '';
                        if (weaponRow) weaponRow.style.display = 'none';
                    } else {
                        if (moneyRow) moneyRow.style.display = 'none';
                        if (weaponRow) weaponRow.style.display = '';
                    }
                });
            }

            var weaponAddBtn = document.getElementById('lootdrop-weapon-add-btn');
            if (weaponAddBtn) {
                weaponAddBtn.addEventListener('click', function () {
                    var input = document.getElementById('lootdrop-weapon-input');
                    var name = input ? input.value.trim().toUpperCase() : '';
                    if (!name) return;
                    if (name.indexOf('WEAPON_') !== 0) name = 'WEAPON_' + name;
                    lootdropWeapons.push(name);
                    if (input) input.value = '';
                    renderLootdropWeaponTags();
                });
            }

            var lootStartBtn = document.getElementById('lootdrop-start-btn');
            var lootStopBtn = document.getElementById('lootdrop-stop-btn');
            if (lootStartBtn) {
                lootStartBtn.addEventListener('click', function () {
                    var dur = parseInt(document.getElementById('lootdrop-duration').value) || 60;
                    var rewardType = document.getElementById('lootdrop-reward-type').value || 'money';
                    var rewardData = {};
                    if (rewardType === 'money') {
                        rewardData.amount = parseInt(document.getElementById('lootdrop-money-amount').value) || 5000;
                    } else {
                        rewardData.weapons = lootdropWeapons.slice();
                    }
                    fetch('https://slang_core/startLootdrop', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({ duration: dur, rewardType: rewardType, rewardData: rewardData })
                    }).catch(function () {});
                });
            }
            if (lootStopBtn) {
                lootStopBtn.addEventListener('click', function () {
                    fetch('https://slang_core/stopLootdrop', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({})
                    }).catch(function () {});
                });
            }

            var arenaStartBtn = document.getElementById('arena-start-btn');
            var arenaStopBtn = document.getElementById('arena-stop-btn');
            if (arenaStartBtn) {
                arenaStartBtn.addEventListener('click', function () {
                    var radius = parseInt(document.getElementById('arena-radius').value) || 30;
                    fetch('https://slang_core/startArena', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({ radius: radius })
                    }).catch(function () {});
                });
            }
            if (arenaStopBtn) {
                arenaStopBtn.addEventListener('click', function () {
                    fetch('https://slang_core/stopArena', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({})
                    }).catch(function () {});
                });
            }

            var arenaJoinBtn = document.getElementById('arena-join-btn');
            if (arenaJoinBtn) {
                arenaJoinBtn.addEventListener('click', function () {
                    fetch('https://slang_core/joinArena', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({})
                    }).catch(function () {});
                });
            }

            var selectFightersBtn = document.getElementById('arena-select-fighters-btn');
            if (selectFightersBtn) {
                selectFightersBtn.addEventListener('click', function () {
                    if (arenaSelectedFighters.length === 2) {
                        fetch('https://slang_core/selectFighters', {
                            method: 'POST',
                            headers: { 'Content-Type': 'application/json' },
                            body: JSON.stringify({ src1: arenaSelectedFighters[0], src2: arenaSelectedFighters[1] })
                        }).catch(function () {});
                    }
                });
            }

            var startFightBtn = document.getElementById('arena-start-fight-btn');
            if (startFightBtn) {
                startFightBtn.addEventListener('click', function () {
                    fetch('https://slang_core/startFight', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({})
                    }).catch(function () {});
                });
            }

            var historyBtn = document.getElementById('arena-history-btn');
            if (historyBtn) {
                historyBtn.addEventListener('click', function () {
                    var historyList = document.getElementById('arena-history-list');
                    if (historyList && historyList.style.display !== 'none') {
                        historyList.style.display = 'none';
                        return;
                    }
                    fetch('https://slang_core/requestArenaHistory', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify({})
                    }).catch(function () {});
                });
            }
        });
    })();

    function renderLootdropWeaponTags() {
        var list = document.getElementById('lootdrop-weapon-list');
        if (!list) return;
        list.innerHTML = '';
        lootdropWeapons.forEach(function (w, idx) {
            var tag = document.createElement('div');
            tag.className = 'lootdrop-weapon-tag';
            tag.innerHTML = UI.escapeHtml(w) + '<span class="lootdrop-weapon-tag-remove" data-idx="' + idx + '">&times;</span>';
            tag.querySelector('.lootdrop-weapon-tag-remove').addEventListener('click', function () {
                lootdropWeapons.splice(parseInt(this.dataset.idx), 1);
                renderLootdropWeaponTags();
            });
            list.appendChild(tag);
        });
    }

    function renderLootdropPlayers(players) {
        var panel = document.getElementById('lootdrop-players-panel');
        var list = document.getElementById('lootdrop-players-list');
        if (!list || !panel) return;

        if (!players || players.length === 0) {
            panel.style.display = 'none';
            return;
        }

        panel.style.display = '';
        list.innerHTML = '';
        players.forEach(function (p) {
            var row = document.createElement('div');
            row.className = 'lootdrop-player-row';
            row.innerHTML =
                '<span class="lootdrop-player-name">' + UI.escapeHtml(p.name) + '</span>' +
                '<span class="lootdrop-player-progress">' + (p.progress || 0) + '%</span>';
            list.appendChild(row);
        });
    }

    function setLootdropUI(active) {
        lootdropIsActive = active;
        var statusEl = document.getElementById('lootdrop-status');
        var startBtn = document.getElementById('lootdrop-start-btn');
        var stopBtn = document.getElementById('lootdrop-stop-btn');
        var progressContainer = document.getElementById('lootdrop-progress-container');
        var playersPanel = document.getElementById('lootdrop-players-panel');
        if (active) {
            if (statusEl) { statusEl.textContent = 'Lootdrop aktiv!'; statusEl.classList.add('active'); }
            if (startBtn) startBtn.style.display = 'none';
            if (stopBtn) stopBtn.style.display = '';
            if (progressContainer) progressContainer.style.display = '';
        } else {
            if (statusEl) { statusEl.textContent = 'Kein aktiver Lootdrop'; statusEl.classList.remove('active'); }
            if (startBtn) startBtn.style.display = '';
            if (stopBtn) stopBtn.style.display = 'none';
            if (progressContainer) progressContainer.style.display = 'none';
            if (playersPanel) playersPanel.style.display = 'none';
            var fill = document.getElementById('lootdrop-progress-fill');
            var text = document.getElementById('lootdrop-progress-text');
            if (fill) fill.style.width = '0%';
            if (text) text.textContent = '0%';
        }
    }

    function setArenaUI(active) {
        arenaIsActive = active;
        var statusEl = document.getElementById('arena-status');
        var startBtn = document.getElementById('arena-start-btn');
        var stopBtn = document.getElementById('arena-stop-btn');
        var joinBtn = document.getElementById('arena-join-btn');
        var playersPanel = document.getElementById('arena-players');
        var fightersPanel = document.getElementById('arena-fighters');
        var startFightBtn = document.getElementById('arena-start-fight-btn');
        if (active) {
            if (statusEl) { statusEl.textContent = 'Arena aktiv!'; statusEl.classList.add('active'); }
            if (startBtn) startBtn.style.display = 'none';
            if (stopBtn) stopBtn.style.display = '';
            if (joinBtn) joinBtn.style.display = '';
            if (playersPanel) playersPanel.style.display = '';
            if (fightersPanel) fightersPanel.style.display = 'none';
            if (startFightBtn) startFightBtn.style.display = 'none';
            fetch('https://slang_core/requestArenaPlayers', {
                method: 'POST',
                headers: { 'Content-Type': 'application/json' },
                body: JSON.stringify({})
            }).catch(function () {});
        } else {
            if (statusEl) { statusEl.textContent = 'Keine aktive Arena'; statusEl.classList.remove('active'); }
            if (startBtn) startBtn.style.display = '';
            if (stopBtn) stopBtn.style.display = 'none';
            if (joinBtn) joinBtn.style.display = 'none';
            if (playersPanel) playersPanel.style.display = 'none';
            if (fightersPanel) fightersPanel.style.display = 'none';
            if (startFightBtn) startFightBtn.style.display = 'none';
            arenaSelectedFighters = [];
            var fighterNames = document.getElementById('arena-fighter-names');
            if (fighterNames) fighterNames.textContent = 'Keine ausgewählt';
        }
    }

    function updateFighterBadges() {
        var list = document.getElementById('arena-players-list');
        if (!list) return;
        var selects = list.querySelectorAll('.arena-player-select');
        selects.forEach(function (el) {
            var src = parseInt(el.dataset.src);
            el.classList.remove('fighter-1', 'fighter-2');
            el.textContent = '';
            var idx = arenaSelectedFighters.indexOf(src);
            if (idx === 0) {
                el.classList.add('fighter-1');
                el.textContent = '1';
            } else if (idx === 1) {
                el.classList.add('fighter-2');
                el.textContent = '2';
            }
        });
    }

    function renderArenaPlayers(players) {
        var list = document.getElementById('arena-players-list');
        var panel = document.getElementById('arena-players');
        if (!list) return;

        if (!players || players.length === 0) {
            if (panel) panel.style.display = 'none';
            list.innerHTML = '';
            arenaSelectedFighters = [];
            return;
        }

        if (panel && arenaIsActive) panel.style.display = '';
        list.innerHTML = '';

        var preserved = arenaSelectedFighters.slice();
        arenaSelectedFighters = [];
        var validSrcs = players.map(function (p) { return p.src; });
        preserved.forEach(function (src) {
            if (validSrcs.indexOf(src) !== -1 && arenaSelectedFighters.length < 2) {
                arenaSelectedFighters.push(src);
            }
        });

        players.forEach(function (p) {
            var row = document.createElement('div');
            row.className = 'arena-player-row';
            row.innerHTML =
                '<span class="arena-player-name">' + UI.escapeHtml(p.name) + '</span>' +
                '<div class="arena-player-select" data-src="' + p.src + '"></div>';

            row.querySelector('.arena-player-select').addEventListener('click', function () {
                var src = parseInt(this.dataset.src);
                var idx = arenaSelectedFighters.indexOf(src);
                if (idx !== -1) {
                    arenaSelectedFighters.splice(idx, 1);
                } else if (arenaSelectedFighters.length < 2) {
                    arenaSelectedFighters.push(src);
                }
                updateFighterBadges();
            });

            list.appendChild(row);
        });

        updateFighterBadges();
    }

    function renderArenaHistory(history) {
        var list = document.getElementById('arena-history-list');
        if (!list) return;
        list.style.display = '';
        if (!history || history.length === 0) {
            list.innerHTML = '<div class="arena-history-empty">Keine Kämpfe bisher.</div>';
            return;
        }
        list.innerHTML = '';
        var reversed = history.slice().reverse();
        reversed.forEach(function (entry) {
            var row = document.createElement('div');
            row.className = 'arena-history-row';
            row.innerHTML =
                '<span class="arena-history-winner">' + UI.escapeHtml(entry.winner) + '</span>' +
                '<span class="arena-history-vs">vs</span>' +
                '<span class="arena-history-loser">' + UI.escapeHtml(entry.loser) + '</span>' +
                '<span class="arena-history-time">' + UI.escapeHtml(entry.time) + '</span>';
            list.appendChild(row);
        });
    }

    /* ── Public API ──────────────────────────────────────────── */

    document.addEventListener('DOMContentLoaded', function () { init(); });

    window.MENU = {
        handle: function (data) {
            switch (data.action) {
                case 'toggleMenu':
                    if (data.visible) {
                        openMenu(data);
                    } else {
                        closeMenu();
                    }
                    return true;
                case 'updateSpawnCounts':
                    currentSpawns.forEach(function (spawn) {
                        if (data.counts[spawn.id] !== undefined) spawn.playerCount = data.counts[spawn.id];
                    });
                    grid.querySelectorAll('.spawn-card').forEach(function (card) {
                        var id = card.dataset.spawnId;
                        if (data.counts[id] !== undefined) {
                            var el = card.querySelector('.spawn-card-players');
                            if (el) el.textContent = data.counts[id] + ' SPIELER';
                        }
                    });
                    return true;
                case 'updateSpawnLocks':
                    currentSpawns.forEach(function (spawn) {
                        if (data.locks[spawn.id] !== undefined) spawn.locked = data.locks[spawn.id];
                    });
                    renderSpawnCards(currentSpawns);
                    return true;
                case 'menuUpdateMoney':
                    if (data.money !== undefined) {
                        currentMoney = data.money;
                        updateShopBalance(currentMoney);
                    }
                    return true;
                case 'purchaseResult':
                    if (data.success && data.newMoney !== undefined) {
                        currentMoney = data.newMoney;
                        updateShopBalance(currentMoney);
                        if (data.itemId) {
                            ownedWeapons.push(data.itemId.toUpperCase());
                            shopGrid.querySelectorAll('.shop-card').forEach(function (card) {
                                if (card.dataset.itemId && card.dataset.itemId.toUpperCase() === data.itemId.toUpperCase()) {
                                    card.classList.add('owned');
                                    var btn = card.querySelector('.shop-card-buy');
                                    if (btn) {
                                        btn.textContent = 'VORHANDEN';
                                        btn.disabled = true;
                                    }
                                }
                            });
                        }
                    }
                    return true;
                case 'leaderboardData':
                    renderLeaderboard(data.data);
                    return true;
                case 'squadList':
                    renderSquadList(data.squads);
                    return true;
                case 'squadUpdate':
                    renderSquadMembers(data.members, data.isOwner);
                    updateSquadOverlay(data.members);
                    return true;
                case 'squadLeft':
                    clearSquadState();
                    updateSquadOverlay([]);
                    return true;
                case 'ffaCounts':
                    ffaCounts = data.counts || {};
                    renderFFAMaps(ffaMaps, ffaCounts, currentFFAMap);
                    return true;
                case 'ffaJoined':
                    currentFFAMap = data.mapId;
                    renderFFAMaps(ffaMaps, ffaCounts, currentFFAMap);
                    return true;
                case 'ffaLeft':
                    currentFFAMap = null;
                    renderFFAMaps(ffaMaps, ffaCounts, currentFFAMap);
                    return true;
                case 'lootdropStarted':
                    setLootdropUI(true);
                    return true;
                case 'lootdropProgress':
                    var fill = document.getElementById('lootdrop-progress-fill');
                    var text = document.getElementById('lootdrop-progress-text');
                    if (fill) fill.style.width = data.progress + '%';
                    if (text) text.textContent = data.progress + '%';
                    return true;
                case 'lootdropStopped':
                    setLootdropUI(false);
                    return true;
                case 'lootdropPlayers':
                    renderLootdropPlayers(data.players || []);
                    return true;
                case 'arenaStarted':
                    setArenaUI(true);
                    return true;
                case 'arenaStopped':
                    setArenaUI(false);
                    return true;
                case 'arenaFightersSet':
                    var fighterNames = document.getElementById('arena-fighter-names');
                    var fightersPanel = document.getElementById('arena-fighters');
                    var startFightBtn = document.getElementById('arena-start-fight-btn');
                    if (fighterNames) fighterNames.textContent = data.fighter1 + ' vs ' + data.fighter2;
                    if (fightersPanel) fightersPanel.style.display = '';
                    if (startFightBtn) startFightBtn.style.display = '';
                    return true;
                case 'arenaFightStarted':
                    var startFightBtn2 = document.getElementById('arena-start-fight-btn');
                    if (startFightBtn2) startFightBtn2.style.display = 'none';
                    return true;
                case 'arenaFightResult':
                    var fNames = document.getElementById('arena-fighter-names');
                    var fPanel = document.getElementById('arena-fighters');
                    var sfBtn = document.getElementById('arena-start-fight-btn');
                    if (fNames) fNames.textContent = 'Keine ausgewählt';
                    if (sfBtn) sfBtn.style.display = 'none';
                    arenaSelectedFighters = [];
                    updateFighterBadges();
                    return true;
                case 'arenaPlayers':
                    renderArenaPlayers(data.players || []);
                    return true;
                case 'arenaHistory':
                    renderArenaHistory(data.history || []);
                    return true;
                case 'addEventSpawn':
                    if (data.spawn) {
                        var exists = false;
                        currentSpawns.forEach(function (s) { if (s.id === data.spawn.id) exists = true; });
                        if (!exists) {
                            currentSpawns.push(data.spawn);
                            renderSpawnCards(currentSpawns);
                        }
                    }
                    return true;
                case 'removeEventSpawn':
                    if (data.spawnId) {
                        currentSpawns = currentSpawns.filter(function (s) { return s.id !== data.spawnId; });
                        renderSpawnCards(currentSpawns);
                    }
                    return true;
                default:
                    return false;
            }
        }
    };
})();
