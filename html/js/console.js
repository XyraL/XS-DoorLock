const Console = (() => {
    const S = {
        open: false,
        data: null,
        building: null,
        doorId: null,
        draft: null,
        dirty: false,
        query: '',
        scan: null,
        map: null,
        showCode: false,
        modal: null,
        at: null,
        busy: false,
    };

    const AUTOLOCK = [[0, 'Off'], [3, '3 seconds'], [5, '5 seconds'], [8, '8 seconds'], [15, '15 seconds'], [30, '30 seconds'], [60, '1 minute'], [300, '5 minutes']];
    const SOUNDS = [['auto', 'Matches the lock'], ['bolt', 'Bolt'], ['maglock', 'Maglock'], ['click', 'Click'], ['shackle', 'Padlock'], ['motor', 'Motor'], ['none', 'None']];
    const REACH = [1, 1.5, 2, 2.5, 3, 4, 5];
    const TRIES = [1, 2, 3, 4, 5, 10];
    const LOCKOUT = [[15, '15 seconds'], [30, '30 seconds'], [60, '1 minute'], [120, '2 minutes'], [300, '5 minutes'], [600, '10 minutes']];
    const SPEEDS = [[0.5, 'Slow'], [1, 'Normal'], [2, 'Fast'], [4, 'Very fast']];

    const defaults = () => (S.data && S.data.defaults) || {};
    const matches = (n) => `${n} match${n === 1 ? '' : 'es'}`;
    const tries = (n) => (n === 1 ? '1 wrong try' : `${n} wrong tries`);
    const doors = () => (S.data ? S.data.doors : []);
    const byId = (id) => doors().find((d) => d.id === id);
    const buildingOf = (id) => ((S.data && S.data.buildings) || []).find((b) => b.id === id);
    const clone = (o) => JSON.parse(JSON.stringify(o));

    function inBuilding(bid) {
        return doors().filter((d) => (bid === 'none' ? !(d.building && buildingOf(d.building)) : d.building === bid));
    }

    function middle(list) {
        const pts = list.map((d) => d.center).filter(Boolean);
        if (!pts.length) return null;
        const s = pts.reduce((a, p) => ({ x: a.x + p.x, y: a.y + p.y, z: a.z + p.z }), { x: 0, y: 0, z: 0 });
        return { x: s.x / pts.length, y: s.y / pts.length, z: s.z / pts.length };
    }

    const jobDef = (name) => (S.data.jobs || []).find((j) => j.name === name);
    const gangDef = (name) => (S.data.gangs || []).find((g) => g.name === name);

    function gradeName(def, level) {
        const g = def && def.grades.find((x) => x.level === level);
        return g ? g.label : `Grade ${level}`;
    }

    function groupText(kind, entry) {
        const def = kind === 'job' ? jobDef(entry.name) : gangDef(entry.name);
        const label = def ? def.label : entry.name;
        if (!entry.grade) return label;
        return `${label} · ${gradeName(def, entry.grade)}+`;
    }

    function lockDefaults(id) {
        return (S.data.locks && S.data.locks[id]) || {};
    }

    function toast(text, ok = true) {
        const el = $('#toast');
        el.className = `toast ${ok ? 'ok' : 'bad'}`;
        el.innerHTML = `${ok ? Glyph.check : Glyph.warn}<span>${esc(text)}</span>`;
        clearTimeout(toast.timer);
        toast.timer = setTimeout(() => el.classList.add('hidden'), 3200);
    }

    function setDirty(on = true) {
        S.dirty = on;
        renderFoot();
    }

    function whoChips(door) {
        const a = door.access || {};
        const out = [];
        if (a.everyone) out.push('<span class="ch all"><i></i>Everyone</span>');
        (a.jobs || []).forEach((j) => out.push(`<span class="ch job"><i></i>${esc(groupText('job', j))}</span>`));
        (a.gangs || []).forEach((g) => out.push(`<span class="ch gang"><i></i>${esc(groupText('gang', g))}</span>`));
        const civ = a.civilians || [];
        if (civ.length === 1) out.push(`<span class="ch civ"><i></i>${esc(civ[0].name)}</span>`);
        else if (civ.length > 1) out.push(`<span class="ch civ"><i></i>${civ.length} people</span>`);
        if (!out.length) out.push('<span class="ch none">Nobody yet</span>');
        return out.join('');
    }

    function frontOf(door) {
        const base = door.device || door.center;
        const h = (door.device ? door.device.h : (door.entities && door.entities[0] && door.entities[0].h)) || 0;
        const r = (h * Math.PI) / 180;
        const dist = door.device ? 0.9 : 1.3;
        return {
            point: { x: base.x - Math.sin(r) * dist, y: base.y + Math.cos(r) * dist, z: door.center.z },
            heading: (h + 180) % 360,
        };
    }

    function render() {
        if (!S.data) return;
        renderSide();
        renderHead();
        renderBody();
        renderDrawer();
        refreshMap();
    }

    function renderSide() {
        const list = (S.data.buildings || []).map((b) => {
            const own = inBuilding(b.id);
            const open = own.filter((d) => !d.state).length;
            const area = own.length ? `${plural(own.length, 'door')}${open ? ` · ${open} open` : ''}` : 'No doors yet';
            return `<button class="bld ${S.building === b.id && !S.scan ? 'sel' : ''}" data-act="building" data-id="${b.id}">
                <b>${esc(b.name)}</b><small>${esc(area)}</small>
                <div class="bar"><i style="width:${own.length ? (open / own.length) * 100 : 0}%"></i></div></button>`;
        });

        const loose = inBuilding('none');
        if (loose.length) {
            list.push(`<button class="bld unsorted ${S.building === 'none' && !S.scan ? 'sel' : ''}" data-act="building" data-id="none">
                <b>Not in a building</b><small>${plural(loose.length, 'door')}</small><div class="bar"><i style="width:${(loose.filter((d) => !d.state).length / loose.length) * 100}%"></i></div></button>`);
        }

        const total = doors().length;
        const me = S.data.me || {};
        $('#side').innerHTML = `
            <div class="brand"><span class="mark">${Glyph.lock}</span><div><b>XS DoorLock</b><small>${esc(S.data.server || '')}</small></div>
                <button class="x" data-act="close" title="Close">${Glyph.x}</button></div>
            <div class="sh"><span>Buildings · ${(S.data.buildings || []).length}</span><button data-act="newBuilding">${Glyph.plus}New</button></div>
            <div class="blist">${list.join('') || '<p class="hint" style="padding:0 10px">No buildings yet. Make one, or scan a building to start.</p>'}</div>
            <div class="me"><span class="av">${esc((me.name || 'A').slice(0, 1).toUpperCase())}</span><div><b>${esc(me.name || 'Admin')}</b><small>Admin · ${plural(total, 'door')}</small></div></div>`;
    }

    function currentList() {
        const q = S.query.trim().toLowerCase();
        if (q) {
            return doors().filter((d) => d.name.toLowerCase().includes(q) || String(d.id) === q
                || ((buildingOf(d.building) || {}).name || '').toLowerCase().includes(q));
        }
        if (S.building === null) return [];
        return inBuilding(S.building);
    }

    function renderHead() {
        const head = $('#mainHead');

        if (S.scan) {
            const picked = S.scan.results.filter((r) => r.checked).length;
            head.innerHTML = `
                <div><h1>Scan results</h1><div class="sub">${Glyph.scan}${plural(S.scan.results.length, 'door')} found near you · ${picked} ticked</div></div>
                <span class="sp"></span>
                <button class="b2" data-act="look">${Glyph.look}Look around</button>
                <button class="b2" data-act="scan">${Glyph.refresh}Scan again</button>
                <button class="b2" data-act="scanCancel">Cancel</button>`;
            return;
        }

        const b = typeof S.building === 'number' ? buildingOf(S.building) : null;
        const own = S.building === null ? [] : inBuilding(S.building);
        const open = own.filter((d) => !d.state).length;
        const title = S.query ? 'Search' : b ? b.name : S.building === 'none' ? 'Not in a building' : 'All buildings';
        const sub = S.query ? matches(currentList().length) : S.building !== null ? `${plural(own.length, 'door')} · ${open} open` : 'Pick a building, or add one';

        head.innerHTML = `
            <div style="min-width:0"><h1>${esc(title)}${b ? `<button class="iconbtn" data-act="buildingMenu" title="Building options">${Glyph.more}</button>` : ''}</h1>
                <div class="sub">${Glyph.building}${esc(sub)}</div></div>
            <span class="sp"></span>
            <label class="search">${Glyph.search}<input id="searchBox" placeholder="Search every door" value="${esc(S.query)}"></label>
            <button class="b2" data-act="scan">${Glyph.scan}Scan building</button>
            <button class="b2 pri" data-act="addDoor">${Glyph.plus}Add door</button>`;
    }

    function renderBody() {
        const body = $('#mainBody');

        if (S.scan) {
            const rows = S.scan.results.map((r, i) => `
                <div class="scanrow ${r.checked ? '' : 'off'}" data-scan="${i}">
                    <span class="cb ${r.checked ? 'on' : ''}" data-act="scanTick" data-index="${i}">${Glyph.check}</span>
                    <span class="num">${i + 1}</span>
                    <input class="nm2" data-scan-name="${i}" value="${esc(r.name)}">
                    <select class="sel2" data-scan-type="${i}">${DOOR_TYPES.map((t) => `<option value="${t.id}" ${t.id === r.type ? 'selected' : ''} ${t.leaves !== r.entities.length ? 'disabled' : ''}>${esc(t.name)}</option>`).join('')}</select>
                    <span class="arch">${esc(r.archetype)}<span class="tag ${r.sure ? 'sure' : 'maybe'}">${r.sure ? 'DOOR' : 'MAYBE'}</span></span>
                    <span class="dist">${Number(r.distance || 0).toFixed(1)} m</span>
                </div>`).join('');
            body.innerHTML = S.scan.results.length
                ? `<div class="scanrow th" style="min-height:42px"><span></span><span>#</span><span>Name</span><span>Type</span><span>Model</span><span style="text-align:right">Away</span></div><div class="rows">${rows}</div>`
                : `<div class="empty"><b>No doors found</b><p>Stand inside or right next to the building and scan again. Doors only show up once the building has loaded around you.</p></div>`;
            return;
        }

        if (!doors().length && !(S.data.buildings || []).length) {
            body.innerHTML = `<div class="empty"><b>Set up your first doors</b><p>Everything happens in game. Walk to the building you want to lock up, then come back here.</p>
                <div class="steps"><div><i>1</i><span>Walk to the building. Press Scan building to find every door in it at once.</span></div>
                <div><i>2</i><span>Or press Add door and aim at one door.</span></div>
                <div><i>3</i><span>Pick the lock, then who can open it: jobs, gangs or named people.</span></div></div></div>`;
            return;
        }

        const list = currentList();
        if (!list.length) {
            const searching = S.query.length > 0;
            const title = searching ? 'Nothing matches' : 'No doors here yet';
            const tip = searching ? 'Try another name.' : 'Walk to this building and press Scan building, or Add door to pick one by hand.';
            body.innerHTML = S.building === null && !searching
                ? '<div class="empty"><b>Pick a building</b><p>Choose one on the left or on the map.</p></div>'
                : `<div class="empty"><b>${title}</b><p>${tip}</p></div>`;
            return;
        }

        const rows = list.map((d) => `
            <div class="tr td ${S.doorId === d.id ? 'sel' : ''}" data-act="door" data-id="${d.id}">
                <div class="dn"><span class="ic">${Glyph[d.type] || Glyph.single}</span><div style="min-width:0"><b>${esc(d.name)}</b><small>#${d.id} · ${esc(typeInfo(d.type).name)}${S.query && d.building ? ` · ${esc((buildingOf(d.building) || {}).name || '')}` : ''}</small></div></div>
                <div class="lkc"><span class="dv">${Device(d.lock, { open: !d.state })}</span>${esc(lockInfo(d.lock).name)}</div>
                <div class="chips">${whoChips(d)}</div>
                <div class="st"><span class="pill ${d.state ? 'locked' : 'open'}">${d.state ? Glyph.lock : Glyph.unlock}${d.state ? 'Locked' : 'Open'}</span><span class="sw ${d.state ? '' : 'on'}" data-act="flip" data-id="${d.id}"></span></div>
            </div>`).join('');

        body.innerHTML = `<div class="tr th"><span>Door</span><span>Lock</span><span>Who can open it</span><span style="text-align:right">State</span></div><div class="rows">${rows}</div>`;
    }

    function options(list, value) {
        return list.map(([v, label]) => `<option value="${v}" ${String(v) === String(value) ? 'selected' : ''}>${esc(label)}</option>`).join('');
    }

    function accessRows(a, editable = true) {
        const rows = [];
        if (a.everyone) rows.push(`<div class="grp all"><span class="gi">${Glyph.everyone}</span><b>Everyone</b></div>`);
        (a.jobs || []).forEach((j, i) => {
            const def = jobDef(j.name);
            rows.push(`<div class="grp job"><span class="gi">${Glyph.job}</span><b>${esc(def ? def.label : j.name)}</b>
                <select class="sel2" data-grade="jobs" data-index="${i}">${(def ? def.grades : [{ level: j.grade, label: `Grade ${j.grade}` }]).map((g) => `<option value="${g.level}" ${g.level === j.grade ? 'selected' : ''}>${g.level === 0 ? 'Any rank' : `${esc(g.label)} and up`}</option>`).join('')}</select>
                ${editable ? `<button class="mini" data-act="removeAccess" data-kind="jobs" data-index="${i}">${Glyph.x}</button>` : ''}</div>`);
        });
        (a.gangs || []).forEach((g, i) => {
            const def = gangDef(g.name);
            rows.push(`<div class="grp gang"><span class="gi">${Glyph.gang}</span><b>${esc(def ? def.label : g.name)}</b>
                <select class="sel2" data-grade="gangs" data-index="${i}">${(def ? def.grades : [{ level: g.grade, label: `Grade ${g.grade}` }]).map((x) => `<option value="${x.level}" ${x.level === g.grade ? 'selected' : ''}>${x.level === 0 ? 'Any rank' : `${esc(x.label)} and up`}</option>`).join('')}</select>
                ${editable ? `<button class="mini" data-act="removeAccess" data-kind="gangs" data-index="${i}">${Glyph.x}</button>` : ''}</div>`);
        });
        (a.civilians || []).forEach((c, i) => {
            rows.push(`<div class="grp civ"><span class="gi">${Glyph.civ}</span><b>${esc(c.name)}</b><span class="cid">${esc(c.citizenid)}</span>
                ${editable ? `<button class="mini" data-act="removeAccess" data-kind="civilians" data-index="${i}">${Glyph.x}</button>` : ''}</div>`);
        });
        return rows.join('');
    }

    function lockSection(d, template) {
        const lock = d.lock;
        const tiles = LOCKS.map((l) => `<button class="dvt ${l.id === lock ? 'on' : ''}" data-act="lock" data-id="${l.id}"><span class="dv">${Device(l.id, { led: 'off' })}</span>${l.short}</button>`).join('');
        let extra = '';

        if (lock === 'keypad' || lock === 'padlock') {
            const n = lock === 'padlock' ? defaults().padlockDigits || 4 : null;
            const ph = lock === 'padlock' ? `${n} digits` : `${defaults().keypadMin || 4} to ${defaults().keypadMax || 8} digits`;
            extra += `
                <div class="kv"><span class="k">${lock === 'padlock' ? 'Combination' : 'Code'}</span><span class="v"><span class="code"><input data-field="code" type="${S.showCode ? 'text' : 'password'}" inputmode="numeric" maxlength="${lock === 'padlock' ? n : defaults().keypadMax || 8}" placeholder="${ph}" value="${esc(d.code || '')}"><button class="mini" data-act="showCode" title="Show">${Glyph.show}</button></span></span></div>
                <div class="kv"><span class="k">Wrong ${lock === 'padlock' ? 'combination' : 'code'}</span><span class="v">
                    <select class="sel2" data-field="lockout.tries">${options(TRIES.map((n2) => [n2, tries(n2)]), d.lockout.tries)}</select>
                    <select class="sel2" data-field="lockout.seconds">${options(LOCKOUT.map(([s, l]) => [s, `then ${l} out`]), d.lockout.seconds)}</select></span></div>
                <div class="kv"><span class="k">Alarm when it locks out</span><span class="v"><span class="sw ${d.alarm ? 'on' : ''}" data-act="toggle" data-key="alarm"></span></span></div>`;
        }

        if (!template && (lock === 'key' || lock === 'keycard') && d.id) {
            const made = lock === 'key' ? d.keysMade || 0 : d.cardsMade || 0;
            extra += `
                <div class="kv"><span class="k">${lock === 'key' ? 'Keys' : 'Cards'} handed out</span><span class="v">${made} · lock v${d.lockVersion || 1}</span></div>
                <div class="addrow"><button data-act="give" data-kind="${lock === 'key' ? 'key' : 'card'}">${Glyph.give}Give a ${lock === 'key' ? 'key' : 'card'}</button>
                <button data-act="changeLock">${Glyph.refresh}Change the lock</button></div>`;
            if (lock === 'keycard' && d.building) extra += '<div class="hint">Building cards from the building menu open this door too.</div>';
        } else if (!template && (lock === 'key' || lock === 'keycard')) {
            extra += `<div class="hint">Save the door first, then you can hand out ${lock === 'key' ? 'keys' : 'cards'}.</div>`;
        }

        const pick = `<div class="kv"><span class="k">Can be picked</span><span class="v"><span class="sw ${d.pickable ? 'on' : ''}" data-act="toggle" data-key="pickable"></span></span></div>`;

        let device = '';
        const model = lockDefaults(lock).device;
        if (!template && model) {
            device = d.device
                ? `<div class="kv"><span class="k">Wall device</span><span class="v">${esc(d.device.model)}<button class="b2 small" data-act="placeDevice">Move</button><button class="mini" data-act="removeDevice" title="Remove">${Glyph.x}</button></span></div>`
                : `<div class="kv"><span class="k">Wall device</span><span class="v"><button class="b2 small" data-act="placeDevice">${Glyph.device}Put it on the wall</button></span></div>`;
        }

        return `<div class="sect"><h4>Lock</h4><div class="devs">${tiles}</div><div class="hint">${esc(lockHint(d))}</div>${extra}${pick}${device}</div>`;
    }

    function lockHint(d) {
        const info = lockInfo(d.lock);
        const a = d.access || {};
        const listed = a.everyone || (a.jobs || []).length || (a.gangs || []).length || (a.civilians || []).length;
        return d.strict && info.strict && listed ? info.strict : info.hint;
    }

    const STILL = {
        keypad: { label: 'Still type the code', on: 'type the code too', thing: 'the code', other: 'the code' },
        padlock: { label: 'Still need the combination', on: 'need the combination too', thing: 'the combination', other: 'it' },
        keycard: { label: 'Still swipe a card', on: 'swipe a card too', thing: 'a card', other: 'one' },
        key: { label: 'Still need the key', on: 'need the key too', thing: 'the key', other: 'it' },
    };

    function stillRow(d, nobody) {
        const s = STILL[d.lock];
        if (!s || nobody) return '';
        const hint = d.strict
            ? `Only people on the list get in, and they ${s.on}.`
            : `People on the list open it without ${s.thing}. Anyone else needs ${s.other}.`;
        return `<div class="kv still"><span class="k">${esc(s.label)}</span><span class="v"><span class="sw ${d.strict ? 'on' : ''}" data-act="toggle" data-key="strict"></span></span></div>
            <div class="hint still-hint">${hint}</div>`;
    }

    function whoSection(d) {
        const a = d.access;
        const rows = accessRows(a);
        const nobody = !a.everyone && !a.jobs.length && !a.gangs.length && !a.civilians.length;
        const codeLock = d.lock === 'keypad' || d.lock === 'padlock' || d.lock === 'key' || d.lock === 'keycard';
        return `<div class="sect"><h4>Who can open it <span class="aside">On duty only <span class="sw ${d.onDuty ? 'on' : ''}" data-act="toggle" data-key="onDuty"></span></span></h4>
            ${rows}
            ${nobody ? `<div class="nobody">${codeLock ? 'Nobody is on the list, so only the ' + (d.lock === 'key' ? 'key' : d.lock === 'keycard' ? 'card' : 'code') + ' opens it.' : 'Nobody can open this door yet. Add a job, a gang or a person.'}</div>` : ''}
            <div class="addrow"><button data-act="addJob">${Glyph.plus}Job</button><button data-act="addGang">${Glyph.plus}Gang</button><button data-act="addCivilian">${Glyph.plus}Civilian</button>
            <button data-act="toggle" data-key="access.everyone">${a.everyone ? Glyph.x : Glyph.plus}Everyone</button></div>
            ${stillRow(d, nobody)}</div>`;
    }

    function moreSection(d, template) {
        const t = typeInfo(d.type);
        return `<div class="sect"><h4>More</h4>
            <div class="kv"><span class="k">Locks itself after</span><span class="v"><select class="sel2" data-field="autoLock">${options(AUTOLOCK, d.autoLock)}</select></span></div>
            <div class="kv"><span class="k">Sound</span><span class="v"><select class="sel2" data-field="sound">${options(SOUNDS, d.sound)}</select><button class="mini" data-act="preview" title="Play">${Glyph.play}</button></span></div>
            <div class="kv"><span class="k">How close you need to be</span><span class="v"><select class="sel2" data-field="reach">${options(REACH.map((r) => [r, `${r} m`]), d.reach)}</select></span></div>
            <div class="kv"><span class="k">Locked after a restart</span><span class="v"><span class="sw ${d.defaultLocked ? 'on' : ''}" data-act="toggle" data-key="defaultLocked"></span></span></div>
            <div class="kv"><span class="k">Hide the lock icon</span><span class="v"><span class="sw ${d.hidden ? 'on' : ''}" data-act="toggle" data-key="hidden"></span></span></div>
            ${t.auto ? `<div class="kv"><span class="k">Stays open while unlocked</span><span class="v"><span class="sw ${d.holdOpen ? 'on' : ''}" data-act="toggle" data-key="holdOpen"></span></span></div>` : ''}
            ${t.auto || t.turn ? `<div class="kv"><span class="k">Speed</span><span class="v"><select class="sel2" data-field="rate">${options(SPEEDS, d.rate || 1)}</select></span></div>` : ''}
            ${t.turn && !template ? `<div class="kv"><span class="k">Opens by</span><span class="v"><select class="sel2" data-field="angle">${options([-120, -90, -80, -60, 60, 80, 90, 120].map((v) => [v, `${v > 0 ? '+' : ''}${v}°`]), d.angle)}</select></span></div>` : ''}
        </div>`;
    }

    function doorSection(d) {
        const t = typeInfo(d.type);
        const mismatch = (d.entities || []).length !== t.leaves;
        const blds = [[0, 'Not in a building'], ...(S.data.buildings || []).map((b) => [b.id, b.name])];
        return `<div class="sect"><h4>Door</h4>
            <div class="types">${DOOR_TYPES.map((x) => `<button class="tyt ${x.id === d.type ? 'on' : ''}" data-act="type" data-id="${x.id}">${Glyph[x.id]}${esc(x.name)}</button>`).join('')}</div>
            ${mismatch ? `<div class="warnbox">${Glyph.warn}<span>A ${esc(t.name.toLowerCase())} door needs ${plural(t.leaves, 'door')} picked. Pick ${t.leaves === 2 ? 'both' : 'it'} again.</span></div>` : ''}
            <div class="kv" style="margin-top:6px"><span class="k">Building</span><span class="v"><select class="sel2" data-field="building">${options(blds, d.building || 0)}</select></span></div>
            <div class="kv"><span class="k">In the world</span><span class="v"><button class="b2 small" data-act="repick">${Glyph.look}Pick ${t.leaves === 2 ? 'both doors' : 'the door'} again</button></span></div>
        </div>`;
    }

    function renderDrawer() {
        const el = $('#drawer');

        if (S.scan) {
            const d = S.scan.template;
            const blds = [['current', 'Pick a building'], ...(S.data.buildings || []).map((b) => [b.id, b.name]), ['new', 'A new building']];
            const count = S.scan.results.filter((r) => r.checked).length;
            el.innerHTML = `
                <div class="hero" style="display:block">
                    <div class="k">Settings for every ticked door</div>
                    <div class="meta" style="margin-top:10px;line-height:1.5">You can change any door on its own afterwards. Hover a row to see the door outlined in the world.</div>
                    <div class="kv" style="margin-top:12px"><span class="k">Put them in</span><span class="v"><select class="sel2" data-scan-building>${options(blds, S.scan.building)}</select></span></div>
                    ${S.scan.building === 'new' ? `<label class="field" style="margin:6px 0 0">${Glyph.building}<input data-scan-newname placeholder="Building name" value="${esc(S.scan.newName)}"></label>` : ''}
                    ${copiedNote(d, true)}
                </div>
                <div class="dbody">${lockSection(d, true)}${whoSection(d)}${moreSection(d, true)}</div>
                <div class="dfoot"><span class="note">${plural(count, 'door')} ticked</span><button class="b2 pri" data-act="scanAdd" ${count ? '' : 'disabled'}>${Glyph.plus}Add ${plural(count, 'door')}</button></div>`;
            return;
        }

        const d = S.draft;
        if (!d) {
            el.innerHTML = `<div class="dempty"><div class="art">${['keypad', 'fingerprint', 'keycard'].map((k) => `<span>${Device(k, { led: 'off' })}</span>`).join('')}</div>
                <b>Pick a door</b><p>Click a door in the list or on the map to set its lock and who can open it.</p></div>`;
            return;
        }

        const live = d.id ? byId(d.id) : null;
        const locked = live ? live.state : d.defaultLocked;
        const b = buildingOf(d.building);
        el.innerHTML = `
            <div class="hero">
                <span class="dev">${Device(d.lock, { open: !locked })}</span>
                <div class="info">
                    <div class="k">${d.id ? `Door ${d.id}` : 'New door'}${b ? ` · ${esc(b.name)}` : ''}</div>
                    <input class="nm" data-field="name" maxlength="48" value="${esc(d.name)}">
                    <div class="meta">${esc(typeInfo(d.type).name)} door${d.archetype ? ` · ${esc(d.archetype)}` : ''}</div>
                    ${live ? `<div class="lockrow ${locked ? '' : 'open'}">${locked ? Glyph.lock : Glyph.unlock}<div><b>${locked ? 'Locked' : 'Open'}</b><small>${d.autoLock ? `Locks itself ${d.autoLock} s after opening` : 'Stays how it is left'}</small></div><span class="sw ${locked ? '' : 'on'}" data-act="flip" data-id="${live.id}"></span></div>` : ''}
                    <div class="acts">
                        <button data-act="goto">${Glyph.tp}Go to door</button>
                        ${live ? `<button data-act="copy">${Glyph.copy}Copy to…</button><button class="del" data-act="delete">${Glyph.trash}Delete</button>` : ''}
                    </div>
                </div>
            </div>
            <div class="dbody">${!d.id ? copiedNote(d, false) : ''}${lockSection(d, false)}${whoSection(d)}${doorSection(d)}${moreSection(d, false)}</div>
            <div class="dfoot" id="dfoot"></div>`;
        renderFoot();
    }

    function renderFoot() {
        const foot = $('#dfoot');
        if (!foot || !S.draft) return;
        const isNew = !S.draft.id;
        foot.innerHTML = `<span class="note ${S.dirty ? 'dirty' : ''}">${isNew ? 'Not saved yet' : S.dirty ? 'Unsaved changes' : 'Everything is saved'}</span>
            ${S.dirty || isNew ? '<button class="b2" data-act="discard">Discard</button>' : ''}
            <button class="b2 pri" data-act="save" ${S.dirty || isNew ? '' : 'disabled'}>${isNew ? 'Add door' : 'Save changes'}</button>`;
    }

    function refreshMap() {
        if (!S.map) return;
        S.map.clear();

        (S.data.buildings || []).forEach((b) => {
            const own = inBuilding(b.id);
            const c = middle(own);
            if (!c) return;
            const open = own.filter((d) => !d.state).length;
            const sel = S.building === b.id;
            if (sel && (S.scan || own.length)) return;
            S.map.pin(c, { selected: sel, label: sel || S.building === null ? b.name : null, sub: sel ? `${plural(own.length, 'door')} · ${open} open` : null, onClick: () => selectBuilding(b.id) });
        });

        if (S.scan) {
            S.scan.results.forEach((r, i) => S.map.dot(r.center, { text: i + 1, locked: !r.checked, title: r.name }));
            return;
        }

        if (S.building !== null) {
            inBuilding(S.building).forEach((d) => S.map.dot(d.center, {
                text: '', locked: d.state, selected: S.doorId === d.id, title: d.name, onClick: () => selectDoor(d.id),
            }));
        }
    }

    function focusMap() {
        if (!S.map) return;
        if (S.scan) {
            S.map.fit(S.scan.results.map((r) => r.center), 6.5);
            return;
        }
        if (S.draft && S.draft.center) {
            S.map.view(S.draft.center, 6.5);
            return;
        }
        if (S.building !== null) {
            const c = middle(inBuilding(S.building));
            if (c) { S.map.view(c, 6); return; }
        }
        const all = (S.data.buildings || []).map((b) => middle(inBuilding(b.id))).filter(Boolean);
        if (all.length) S.map.fit(all, 4);
        else if (S.at) S.map.view(S.at, 4);
        else S.map.fit([], 4);
    }

    function guardDirty(next) {
        if (!S.dirty) { next(); return; }
        modal({
            title: 'Unsaved changes',
            body: '<p>This door has changes that are not saved yet.</p>',
            buttons: [['Keep editing', 'close'], ['Discard', 'discardGo', 'danger']],
            onAction: (act) => { if (act === 'discardGo') { S.dirty = false; closeModal(); next(); } },
        });
    }

    function selectBuilding(id) {
        guardDirty(() => {
            S.building = id;
            S.query = '';
            S.doorId = null;
            S.draft = null;
            S.dirty = false;
            render();
            focusMap();
        });
    }

    function selectDoor(id) {
        if (S.doorId === id && S.draft) return;
        guardDirty(() => {
            const d = byId(id);
            if (!d) return;
            S.doorId = id;
            S.draft = clone(d);
            S.draft.access = S.draft.access || { jobs: [], gangs: [], civilians: [], everyone: false };
            ['jobs', 'gangs', 'civilians'].forEach((k) => { if (!Array.isArray(S.draft.access[k])) S.draft.access[k] = Object.values(S.draft.access[k] || {}); });
            S.draft.lockout = S.draft.lockout || { tries: defaults().lockoutTries || 3, seconds: defaults().lockoutSeconds || 60 };
            S.dirty = false;
            S.showCode = false;
            if (!S.query && d.building !== S.building) S.building = d.building && buildingOf(d.building) ? d.building : 'none';
            render();
            focusMap();
        });
    }

    function newTemplate() {
        return {
            lock: 'button', code: '', alarm: true, pickable: !!lockDefaults('button').pickable, strict: !!lockDefaults('button').strict,
            lockout: { tries: defaults().lockoutTries || 3, seconds: defaults().lockoutSeconds || 60 },
            access: { jobs: [], gangs: [], civilians: [], everyone: false }, onDuty: false,
            autoLock: 0, sound: 'auto', reach: defaults().reach || 2, defaultLocked: true, hidden: false,
            holdOpen: false, rate: null, type: 'single',
        };
    }

    const COPY_FIELDS = ['lock', 'code', 'lockout', 'alarm', 'pickable', 'strict', 'access', 'onDuty', 'autoLock', 'sound', 'reach', 'defaultLocked'];

    function lastDoorIn(bid) {
        if (typeof bid !== 'number') return null;
        const list = inBuilding(bid);
        if (!list.length) return null;
        return list.reduce((a, b) => (b.id > a.id ? b : a));
    }

    function copySettings(target, from) {
        COPY_FIELDS.forEach((k) => {
            if (from[k] !== undefined && from[k] !== null) target[k] = clone(from[k]);
        });
        target.access = target.access || { jobs: [], gangs: [], civilians: [], everyone: false };
        ['jobs', 'gangs', 'civilians'].forEach((k) => {
            if (!Array.isArray(target.access[k])) target.access[k] = Object.values(target.access[k] || {});
        });
        target.copiedFrom = from.name;
        return target;
    }

    function copiedNote(d, scan) {
        if (!d.copiedFrom) return '';
        const what = scan ? 'Every ticked door gets' : 'Set up like';
        const tail = scan ? 'lock and people' : ': the same lock and the same people';
        return `<div class="copied">${Glyph.copy}<span>${what} <b>${esc(d.copiedFrom)}</b>${scan ? '’s ' : ''}${tail}. Change anything you like.</span><button data-act="startBlank">Start blank</button></div>`;
    }

    function newDraft(picked, type) {
        const t = typeInfo(type);
        const d = newTemplate();
        const base = lastDoorIn(typeof S.building === 'number' ? S.building : null);
        if (base) copySettings(d, base);
        return Object.assign(d, {
            id: null,
            name: 'New door',
            type,
            building: typeof S.building === 'number' ? S.building : null,
            entities: picked.entities,
            center: picked.center,
            archetype: picked.archetype || '',
            device: null,
            holdOpen: type === 'garage',
            angle: t.angle || 0,
            keysMade: 0, cardsMade: 0, lockVersion: 1,
        });
    }

    function setLock(target, id) {
        if (target.lock === id) return;
        const before = target.lock;
        target.lock = id;
        target.pickable = !!lockDefaults(id).pickable;
        target.strict = !!lockDefaults(id).strict;
        if ((before === 'keypad' || before === 'padlock') && before !== id) target.code = '';
        const model = lockDefaults(id).device;
        if (target.device) {
            if (model) target.device.model = model;
            else target.device = null;
        }
    }

    function setPath(obj, path, value) {
        const parts = path.split('.');
        let o = obj;
        for (let i = 0; i < parts.length - 1; i += 1) o = o[parts[i]];
        o[parts[parts.length - 1]] = value;
    }

    function getPath(obj, path) {
        return path.split('.').reduce((o, k) => (o ? o[k] : undefined), obj);
    }

    function editing() {
        return S.scan ? S.scan.template : S.draft;
    }

    function modal(spec) {
        S.modal = spec;
        const back = $('#modalBack');
        back.classList.remove('hidden');
        $('#modal').innerHTML = `
            <div class="mh"><b>${esc(spec.title)}</b><button class="iconbtn" data-act="close-modal">${Glyph.x}</button></div>
            <div class="mb" id="modalBody">${spec.body || ''}</div>
            ${spec.buttons ? `<div class="mf">${spec.buttons.map(([label, act, kind]) => `<button class="b2 ${kind || ''}" data-mact="${act}">${esc(label)}</button>`).join('')}</div>` : ''}`;
        if (spec.onOpen) spec.onOpen();
    }

    function closeModal() {
        S.modal = null;
        $('#modalBack').classList.add('hidden');
        $('#modal').innerHTML = '';
    }

    function groupModal(kind) {
        const list = kind === 'job' ? S.data.jobs || [] : S.data.gangs || [];
        const target = editing();
        const key = kind === 'job' ? 'jobs' : 'gangs';
        const state = { query: '', picked: null, grade: 0 };

        const draw = () => {
            const q = state.query.toLowerCase();
            const rows = list.filter((g) => !q || g.label.toLowerCase().includes(q) || g.name.includes(q)).slice(0, 80).map((g) => `
                <button class="pick ${state.picked === g.name ? 'sel' : ''}" data-mact="pickGroup" data-name="${esc(g.name)}"><span class="gi">${Glyph[kind]}</span><div><b>${esc(g.label)}</b><small>${esc(g.name)} · ${plural(g.grades.length, 'rank')}</small></div></button>`).join('');
            const def = list.find((g) => g.name === state.picked);
            $('#modalBody').innerHTML = `
                <label class="field">${Glyph.search}<input id="groupSearch" placeholder="Search ${kind}s" value="${esc(state.query)}"></label>
                <div>${rows || `<p>No ${kind}s found.</p>`}</div>
                ${def ? `<div class="kv" style="margin-top:10px"><span class="k">Lowest rank that gets in</span><span class="v"><select class="sel2" id="groupGrade">${def.grades.map((g) => `<option value="${g.level}" ${g.level === state.grade ? 'selected' : ''}>${g.level === 0 ? 'Any rank' : `${esc(g.label)} and up`}</option>`).join('')}</select></span></div>` : ''}`;
            const box = $('#groupSearch');
            box.focus();
            box.setSelectionRange(box.value.length, box.value.length);
        };

        modal({
            title: kind === 'job' ? 'Add a job' : 'Add a gang',
            buttons: [['Cancel', 'close'], ['Add', 'addGroup', 'pri']],
            onOpen: draw,
            onInput: (e) => {
                if (e.target.id === 'groupSearch') { state.query = e.target.value; draw(); }
                if (e.target.id === 'groupGrade') state.grade = Number(e.target.value);
            },
            onAction: (act, el) => {
                if (act === 'pickGroup') { state.picked = el.dataset.name; state.grade = 0; draw(); }
                if (act === 'addGroup') {
                    if (!state.picked) { toast(`Pick a ${kind} first.`, false); return; }
                    const g = $('#groupGrade');
                    const grade = g ? Number(g.value) : 0;
                    const listNow = target.access[key];
                    const existing = listNow.find((x) => x.name === state.picked);
                    if (existing) existing.grade = grade; else listNow.push({ name: state.picked, grade });
                    closeModal();
                    if (!S.scan) setDirty();
                    renderDrawer();
                }
            },
        });
    }

    function civilianModal() {
        const target = editing();
        const state = { tab: 'online', query: '', online: null, found: [], timer: null };

        const add = (citizenid, name) => {
            const list = target.access.civilians;
            if (!list.find((c) => c.citizenid === citizenid)) list.push({ citizenid, name });
            closeModal();
            if (!S.scan) setDirty();
            renderDrawer();
        };

        const draw = () => {
            const rows = state.tab === 'online'
                ? (state.online === null ? '<p>Loading the players…</p>' : state.online.length ? state.online.map((p) => `
                    <button class="pick" data-mact="addCiv" data-cid="${esc(p.citizenid)}" data-name="${esc(p.name)}"><span class="gi">${Glyph.civ}</span><div><b>${esc(p.name)}</b><small>${esc(p.citizenid)}</small></div><span class="r">ID ${p.src}</span></button>`).join('') : '<p>Nobody else is online.</p>')
                : state.found.map((p) => `
                    <button class="pick" data-mact="addCiv" data-cid="${esc(p.citizenid)}" data-name="${esc(p.name)}"><span class="gi">${Glyph.civ}</span><div><b>${esc(p.name)}</b><small>${esc(p.citizenid)}</small></div></button>`).join('') || `<p>${state.query.length < 2 ? 'Type at least 2 letters of a name or a citizen ID.' : 'Nobody found.'}</p>`;
            $('#modalBody').innerHTML = `
                <div class="tabs"><button class="${state.tab === 'online' ? 'on' : ''}" data-mact="tab" data-tab="online">Online now</button><button class="${state.tab === 'search' ? 'on' : ''}" data-mact="tab" data-tab="search">Everyone</button></div>
                ${state.tab === 'search' ? `<label class="field">${Glyph.search}<input id="civSearch" placeholder="Name or citizen ID" value="${esc(state.query)}"></label>` : ''}
                <div>${rows}</div>`;
            const box = $('#civSearch');
            if (box) { box.focus(); box.setSelectionRange(box.value.length, box.value.length); }
        };

        modal({
            title: 'Add a civilian',
            buttons: [['Close', 'close']],
            onOpen: async () => {
                draw();
                state.online = (await nui('console:players')) || [];
                if (S.modal) draw();
            },
            onInput: (e) => {
                if (e.target.id !== 'civSearch') return;
                state.query = e.target.value;
                clearTimeout(state.timer);
                state.timer = setTimeout(async () => {
                    state.found = state.query.trim().length >= 2 ? (await nui('console:search', { query: state.query.trim() })) || [] : [];
                    if (S.modal) draw();
                }, 300);
            },
            onAction: (act, el) => {
                if (act === 'tab') { state.tab = el.dataset.tab; draw(); }
                if (act === 'addCiv') add(el.dataset.cid, el.dataset.name);
            },
        });
    }

    function giveModal(kind, id, label) {
        const state = { online: null };
        const draw = () => {
            const rows = state.online === null ? '<p>Loading the players…</p>' : state.online.map((p) => `
                <button class="pick" data-mact="giveTo" data-target="${p.src}"><span class="gi">${Glyph.civ}</span><div><b>${esc(p.name)}</b><small>${esc(p.citizenid)}</small></div><span class="r">ID ${p.src}</span></button>`).join('');
            $('#modalBody').innerHTML = `<p>${esc(label)} goes straight into their pockets.</p>
                <button class="pick" data-mact="giveTo" data-target="me"><span class="gi">${Glyph.give}</span><div><b>Me</b><small>Hand it over yourself</small></div></button>${rows}`;
        };
        modal({
            title: kind === 'key' ? 'Give a key' : 'Give a card',
            buttons: [['Close', 'close']],
            onOpen: async () => {
                draw();
                state.online = (await nui('console:players')) || [];
                if (S.modal) draw();
            },
            onAction: async (act, el) => {
                if (act !== 'giveTo') return;
                const res = await nui('console:give', { kind, id, target: el.dataset.target });
                if (res && res.ok) {
                    if (res.doors) S.data.doors = res.doors;
                    closeModal();
                    toast(`${label} handed over.`);
                    if (S.draft && S.draft.id) {
                        const live = byId(S.draft.id);
                        if (live) { S.draft.keysMade = live.keysMade; S.draft.cardsMade = live.cardsMade; }
                    }
                    render();
                } else {
                    toast((res && res.error) || 'It did not go through.', false);
                }
            },
        });
    }

    function addDoorModal() {
        modal({
            title: 'What kind of door?',
            body: `<p>Then aim at it in the world and press Enter.</p><div class="typegrid">${DOOR_TYPES.map((t) => `
                <button data-mact="pickType" data-type="${t.id}">${Glyph[t.id]}${esc(t.name)}<small>${t.leaves === 2 ? 'Pick both halves' : t.turn ? 'Turns open' : t.auto ? 'Opens by itself' : 'Swings open'}</small></button>`).join('')}</div>`,
            onAction: async (act, el) => {
                if (act !== 'pickType') return;
                const type = el.dataset.type;
                closeModal();
                const t = typeInfo(type);
                const picked = await nui('console:pickDoor', { count: t.leaves, title: `Pick the ${t.name.toLowerCase()} door` });
                if (!picked || !picked.ok) return;
                S.doorId = null;
                S.draft = newDraft(picked, type === 'single' && picked.guess && picked.guess !== 'double' ? picked.guess : type);
                S.dirty = true;
                render();
                focusMap();
            },
        });
    }

    function nameModal(title, value, onSave) {
        modal({
            title,
            body: `<label class="field">${Glyph.building}<input id="nameBox" maxlength="48" placeholder="Name" value="${esc(value || '')}"></label>`,
            buttons: [['Cancel', 'close'], ['Save', 'saveName', 'pri']],
            onOpen: () => { const box = $('#nameBox'); box.focus(); box.select(); },
            onKey: (e) => { if (e.key === 'Enter') S.modal.onAction('saveName'); },
            onAction: (act) => {
                if (act !== 'saveName') return;
                const name = $('#nameBox').value.trim();
                if (!name) { toast('Give it a name.', false); return; }
                onSave(name);
            },
        });
    }

    function buildingMenu() {
        const b = buildingOf(S.building);
        if (!b) return;
        const own = inBuilding(b.id);
        modal({
            title: b.name,
            body: `
                <button class="pick" data-mact="rename"><span class="gi">${Glyph.edit}</span><div><b>Rename</b><small>Change what it is called</small></div></button>
                <button class="pick" data-mact="buildingCard"><span class="gi">${Glyph.keycard}</span><div><b>Give a building card</b><small>Opens every keycard door in ${esc(b.name)}</small></div></button>
                <button class="pick" data-mact="recode"><span class="gi">${Glyph.refresh}</span><div><b>Re-code building cards</b><small>Every building card handed out so far stops working</small></div></button>
                <button class="pick" data-mact="lockAll"><span class="gi">${Glyph.lock}</span><div><b>Lock every door</b><small>${plural(own.length, 'door')}</small></div></button>
                <button class="pick" data-mact="unlockAll"><span class="gi">${Glyph.unlock}</span><div><b>Unlock every door</b><small>${plural(own.length, 'door')}</small></div></button>
                <button class="pick" data-mact="deleteBuilding"><span class="gi" style="color:#ff8b84">${Glyph.trash}</span><div><b>Delete the building</b><small>You choose what happens to its doors</small></div></button>`,
            onAction: async (act) => {
                if (act === 'rename') {
                    nameModal('Rename the building', b.name, async (name) => {
                        const res = await nui('console:building', { action: 'rename', id: b.id, name });
                        if (res && res.ok) { Object.assign(S.data, { doors: res.doors, buildings: res.buildings }); closeModal(); render(); toast('Renamed.'); }
                        else toast((res && res.error) || 'Could not rename it.', false);
                    });
                } else if (act === 'buildingCard') {
                    giveModal('buildingCard', b.id, `A ${b.name} card`);
                } else if (act === 'recode') {
                    const res = await nui('console:building', { action: 'recode', id: b.id });
                    closeModal();
                    if (res && res.ok) toast('Building cards re-coded. The old ones no longer open anything.');
                } else if (act === 'lockAll' || act === 'unlockAll') {
                    closeModal();
                    for (const d of own) await nui('console:state', { id: d.id, locked: act === 'lockAll' });
                    toast(act === 'lockAll' ? 'Everything is locked.' : 'Everything is unlocked.');
                } else if (act === 'deleteBuilding') {
                    let withDoors = false;
                    modal({
                        title: `Delete ${b.name}?`,
                        body: `<p>The building goes. Its ${plural(own.length, 'door')} can stay, out of any building, or go with it.</p>
                            <div class="checkrow" data-mact="withDoors"><span class="cb" id="withDoors">${Glyph.check}</span>Delete its doors too</div>`,
                        buttons: [['Cancel', 'close'], ['Delete', 'confirmDelete', 'danger']],
                        onAction: async (a2) => {
                            if (a2 === 'withDoors') { withDoors = !withDoors; $('#withDoors').classList.toggle('on', withDoors); }
                            if (a2 === 'confirmDelete') {
                                const res = await nui('console:building', { action: 'delete', id: b.id, withDoors });
                                if (res && res.ok) {
                                    Object.assign(S.data, { doors: res.doors, buildings: res.buildings });
                                    closeModal();
                                    S.building = null;
                                    S.draft = null;
                                    S.doorId = null;
                                    S.dirty = false;
                                    render();
                                    focusMap();
                                    toast('Building deleted.');
                                }
                            }
                        },
                    });
                }
            },
        });
    }

    function copyModal() {
        const from = byId(S.draft.id);
        if (!from) return;
        const others = doors().filter((d) => d.id !== from.id && (d.building === from.building));
        const picked = new Set();
        const parts = { lock: true, access: true, extras: false };

        const draw = () => {
            $('#modalBody').innerHTML = `
                <p>Copy ${esc(from.name)}'s settings onto other doors. Their names and places stay the same.</p>
                <div class="checkrow" data-mact="part" data-part="lock"><span class="cb ${parts.lock ? 'on' : ''}">${Glyph.check}</span>The lock (and its code)</div>
                <div class="checkrow" data-mact="part" data-part="access"><span class="cb ${parts.access ? 'on' : ''}">${Glyph.check}</span>Who can open it</div>
                <div class="checkrow" data-mact="part" data-part="extras"><span class="cb ${parts.extras ? 'on' : ''}">${Glyph.check}</span>The rest: auto-lock, sound, reach, hidden</div>
                <div class="sh" style="padding:14px 0 6px"><span>Doors</span><button data-mact="all">${picked.size === others.length ? 'None' : 'All'}</button></div>
                ${others.map((d) => `<div class="checkrow" data-mact="door" data-id="${d.id}"><span class="cb ${picked.has(d.id) ? 'on' : ''}">${Glyph.check}</span>${esc(d.name)} <span class="hint" style="margin:0">#${d.id}</span></div>`).join('') || '<p>No other doors in this building.</p>'}`;
        };

        modal({
            title: 'Copy settings',
            buttons: [['Cancel', 'close'], ['Copy', 'doCopy', 'pri']],
            onOpen: draw,
            onAction: async (act, el) => {
                if (act === 'part') { parts[el.dataset.part] = !parts[el.dataset.part]; draw(); }
                if (act === 'door') { const id = Number(el.dataset.id); if (picked.has(id)) picked.delete(id); else picked.add(id); draw(); }
                if (act === 'all') { if (picked.size === others.length) picked.clear(); else others.forEach((d) => picked.add(d.id)); draw(); }
                if (act === 'doCopy') {
                    if (!picked.size) { toast('Tick at least one door.', false); return; }
                    const res = await nui('console:copy', { from: from.id, to: Array.from(picked), parts });
                    if (res && res.ok) {
                        Object.assign(S.data, { doors: res.doors, buildings: res.buildings });
                        closeModal();
                        render();
                        toast(`Copied onto ${plural(res.copied, 'door')}.`);
                    } else toast('Copy failed.', false);
                }
            },
        });
    }

    async function save() {
        if (!S.draft || S.busy) return;
        const d = S.draft;
        if ((d.lock === 'keypad' || d.lock === 'padlock') && !(d.code || '').length && !d.id) {
            toast(d.lock === 'padlock' ? 'Set a combination first.' : 'Set a code first.', false);
            return;
        }
        S.busy = true;
        const payload = clone(d);
        payload.building = d.building || null;
        const res = await nui('console:save', payload);
        S.busy = false;
        if (!res || !res.ok) {
            toast((res && res.error) || 'It did not save.', false);
            return;
        }
        const saved = res.door;
        const i = S.data.doors.findIndex((x) => x.id === saved.id);
        if (i >= 0) S.data.doors[i] = saved; else S.data.doors.push(saved);
        S.doorId = saved.id;
        S.draft = clone(saved);
        S.dirty = false;
        if (saved.building) S.building = saved.building;
        else S.building = 'none';
        render();
        toast(d.id ? 'Saved. Every player has the change.' : 'Door added. It is live for every player now.');
    }

    async function startScan() {
        guardDirty(async () => {
            toast('Scanning around you…');
            const res = await nui('console:scan');
            if (!res || !res.ok) { toast('The scan failed.', false); return; }
            S.at = res.at || S.at;
            const template = newTemplate();
            const base = lastDoorIn(typeof S.building === 'number' ? S.building : null);
            if (base) copySettings(template, base);
            S.scan = {
                results: (res.results || []).map((r) => Object.assign({}, r)),
                template,
                building: typeof S.building === 'number' ? S.building : 'new',
                newName: '',
            };
            S.draft = null;
            S.doorId = null;
            S.dirty = false;
            render();
            focusMap();
            toast(`${plural(S.scan.results.length, 'door')} found. Untick anything that is not a door.`);
        });
    }

    async function scanAdd() {
        const picked = S.scan.results.filter((r) => r.checked);
        if (!picked.length) return;
        const t = S.scan.template;
        if ((t.lock === 'keypad' || t.lock === 'padlock') && !(t.code || '').length) {
            toast(t.lock === 'padlock' ? 'Set a combination for them first.' : 'Set a code for them first.', false);
            return;
        }
        let building = S.scan.building;
        let newBuilding = null;
        if (building === 'new') {
            newBuilding = (S.scan.newName || '').trim();
            if (!newBuilding) { toast('Name the new building first.', false); return; }
            building = null;
        } else if (building === 'current') {
            toast('Pick which building they go in.', false);
            return;
        }
        S.busy = true;
        const res = await nui('console:bulk', {
            building, newBuilding,
            template: clone(t),
            doors: picked.map((r) => ({ name: r.name, type: r.type, entities: r.entities, center: r.center })),
        });
        S.busy = false;
        if (!res || !res.ok) {
            toast((res && res.failed && res.failed[0]) || 'Nothing was added.', false);
            return;
        }
        Object.assign(S.data, { doors: res.doors, buildings: res.buildings });
        S.scan = null;
        S.building = res.building || S.building;
        render();
        focusMap();
        toast(`${plural(res.created, 'door')} added${res.failed && res.failed.length ? `, ${res.failed.length} skipped` : ''}.`);
    }

    const actions = {
        close: () => close(),
        building: (el) => selectBuilding(el.dataset.id === 'none' ? 'none' : Number(el.dataset.id)),
        door: (el, e) => { if (!e.target.closest('[data-act="flip"]')) selectDoor(Number(el.dataset.id)); },
        flip: async (el) => {
            const d = byId(Number(el.dataset.id));
            if (!d) return;
            await nui('console:state', { id: d.id, locked: !d.state });
        },
        newBuilding: () => nameModal('New building', '', async (name) => {
            const res = await nui('console:building', { action: 'create', name });
            if (res && res.ok) {
                Object.assign(S.data, { doors: res.doors, buildings: res.buildings });
                closeModal();
                S.building = res.building ? res.building.id : S.building;
                S.draft = null;
                S.doorId = null;
                render();
                toast('Building made. Now scan it or add its doors.');
            } else toast((res && res.error) || 'Could not make it.', false);
        }),
        buildingMenu: () => buildingMenu(),
        addDoor: () => guardDirty(() => addDoorModal()),
        scan: () => startScan(),
        scanCancel: async () => { S.scan = null; await nui('console:scanClear'); render(); focusMap(); },
        scanTick: async (el) => {
            const i = Number(el.dataset.index);
            const r = S.scan.results[i];
            r.checked = !r.checked;
            await nui('console:scanCheck', { index: i + 1, checked: r.checked });
            renderHead(); renderBody(); renderDrawer(); refreshMap();
        },
        scanAdd: () => scanAdd(),
        look: () => nui('console:look'),
        lock: (el) => {
            const target = editing();
            setLock(target, el.dataset.id);
            if (!S.scan) setDirty();
            renderDrawer();
        },
        type: (el) => {
            const t = typeInfo(el.dataset.id);
            S.draft.type = t.id;
            if (t.turn) S.draft.angle = t.angle;
            if (t.id === 'garage') S.draft.holdOpen = true;
            setDirty();
            renderDrawer();
        },
        toggle: (el) => {
            const target = editing();
            const key = el.dataset.key;
            setPath(target, key, !getPath(target, key));
            if (!S.scan) setDirty();
            renderDrawer();
        },
        showCode: () => { S.showCode = !S.showCode; renderDrawer(); },
        startBlank: () => {
            const target = editing();
            const blank = newTemplate();
            COPY_FIELDS.forEach((k) => { target[k] = clone(blank[k]); });
            delete target.copiedFrom;
            if (!S.scan) setDirty();
            renderDrawer();
        },
        removeAccess: (el) => {
            const target = editing();
            target.access[el.dataset.kind].splice(Number(el.dataset.index), 1);
            if (!S.scan) setDirty();
            renderDrawer();
        },
        addJob: () => groupModal('job'),
        addGang: () => groupModal('gang'),
        addCivilian: () => civilianModal(),
        preview: () => {
            const target = editing();
            const map = { key: 'bolt', keycard: 'maglock', keypad: 'maglock', padlock: 'shackle', fingerprint: 'maglock', eye: 'maglock', button: 'maglock' };
            const name = target.sound === 'auto' ? map[target.lock] : target.sound;
            if (name !== 'none') Sfx.ui(name, 1.2);
        },
        give: (el) => {
            const d = S.draft;
            if (!d || !d.id) return;
            giveModal(el.dataset.kind, d.id, el.dataset.kind === 'key' ? `A key for ${d.name}` : `A card for ${d.name}`);
        },
        changeLock: () => {
            const d = S.draft;
            modal({
                title: 'Change the lock?',
                body: `<p>Every ${d.lock === 'key' ? 'key' : 'card'} handed out for ${esc(d.name)} stops working. You can hand out new ones straight after.</p>`,
                buttons: [['Cancel', 'close'], ['Change it', 'doChange', 'danger']],
                onAction: async (act) => {
                    if (act !== 'doChange') return;
                    const res = await nui('console:changeLock', { id: d.id });
                    closeModal();
                    if (res && res.ok) {
                        const i = S.data.doors.findIndex((x) => x.id === d.id);
                        if (i >= 0) S.data.doors[i] = res.door;
                        S.draft.lockVersion = res.door.lockVersion;
                        S.draft.keysMade = 0;
                        S.draft.cardsMade = 0;
                        renderDrawer();
                        toast('Lock changed. The old ones no longer fit.');
                    }
                },
            });
        },
        placeDevice: async () => {
            const d = S.draft;
            const model = lockDefaults(d.lock).device;
            if (!model) return;
            const res = await nui('console:placeDevice', { model, near: d.center, entities: d.entities || [] });
            if (res && res.ok) {
                d.device = res.device;
                setDirty();
                renderDrawer();
                toast('Placed. Save the door to keep it.');
            } else if (res && res.error) toast(res.error, false);
        },
        removeDevice: () => { S.draft.device = null; setDirty(); renderDrawer(); },
        repick: async () => {
            const d = S.draft;
            const t = typeInfo(d.type);
            const picked = await nui('console:pickDoor', { count: t.leaves, title: `Pick the ${t.name.toLowerCase()} door` });
            if (!picked || !picked.ok) return;
            d.entities = picked.entities;
            d.center = picked.center;
            d.archetype = picked.archetype || d.archetype;
            setDirty();
            renderDrawer();
            focusMap();
        },
        goto: () => {
            const d = S.draft;
            if (!d || !d.center) return;
            const f = frontOf(d);
            nui('console:teleport', f);
        },
        copy: () => copyModal(),
        delete: () => {
            const d = S.draft;
            modal({
                title: `Delete ${d.name}?`,
                body: '<p>The door goes back to how the map had it. Keys and cards made for it stop doing anything.</p>',
                buttons: [['Cancel', 'close'], ['Delete', 'doDelete', 'danger']],
                onAction: async (act) => {
                    if (act !== 'doDelete') return;
                    const res = await nui('console:delete', { id: d.id });
                    closeModal();
                    if (res && res.ok) {
                        S.data.doors = S.data.doors.filter((x) => x.id !== d.id);
                        S.draft = null;
                        S.doorId = null;
                        S.dirty = false;
                        render();
                        toast('Door deleted.');
                    }
                },
            });
        },
        save: () => save(),
        discard: () => {
            if (S.draft && S.draft.id) {
                S.draft = clone(byId(S.draft.id));
            } else {
                S.draft = null;
            }
            S.dirty = false;
            render();
        },
    };

    document.addEventListener('click', (e) => {
        if (!S.open) return;
        const m = e.target.closest('[data-mact]');
        if (m && S.modal) {
            const act = m.dataset.mact;
            if (act === 'close') { closeModal(); return; }
            if (S.modal.onAction) S.modal.onAction(act, m, e);
            return;
        }
        const el = e.target.closest('[data-act]');
        if (!el) {
            if (e.target.id === 'modalBack') closeModal();
            return;
        }
        if (el.dataset.act === 'close-modal') { closeModal(); return; }
        const fn = actions[el.dataset.act];
        if (fn) fn(el, e);
    });

    document.addEventListener('input', (e) => {
        if (!S.open) return;
        if (S.modal && S.modal.onInput && e.target.closest('#modal')) { S.modal.onInput(e); return; }

        if (e.target.id === 'searchBox') {
            S.query = e.target.value;
            renderBody();
            const sub = $('#mainHead .sub');
            if (sub && S.query) sub.innerHTML = `${Glyph.search}${matches(currentList().length)}`;
            return;
        }

        if (e.target.dataset.scanName !== undefined) {
            S.scan.results[Number(e.target.dataset.scanName)].name = e.target.value.slice(0, 48);
            return;
        }
        if (e.target.dataset.scanNewname !== undefined) {
            S.scan.newName = e.target.value;
            return;
        }

        const field = e.target.dataset.field;
        if (field === 'name' || field === 'code') {
            const target = editing();
            let value = e.target.value;
            if (field === 'code') {
                value = value.replace(/\D/g, '');
                if (value !== e.target.value) e.target.value = value;
            }
            target[field] = value;
            if (!S.scan) setDirty();
        }
    });

    document.addEventListener('change', (e) => {
        if (!S.open) return;
        if (S.modal && S.modal.onInput && e.target.closest('#modal')) { S.modal.onInput(e); return; }

        const target = editing();
        if (e.target.dataset.grade) {
            const list = target.access[e.target.dataset.grade];
            list[Number(e.target.dataset.index)].grade = Number(e.target.value);
            if (!S.scan) setDirty();
            return;
        }
        if (e.target.dataset.scanType !== undefined) {
            S.scan.results[Number(e.target.dataset.scanType)].type = e.target.value;
            return;
        }
        if (e.target.dataset.scanBuilding !== undefined) {
            const v = e.target.value;
            S.scan.building = v === 'new' || v === 'current' ? v : Number(v);
            renderDrawer();
            return;
        }

        const field = e.target.dataset.field;
        if (!field || field === 'name' || field === 'code') return;
        let value = e.target.value;
        if (['autoLock', 'reach', 'rate', 'angle', 'lockout.tries', 'lockout.seconds', 'building'].includes(field)) value = Number(value);
        if (field === 'building' && !value) value = null;
        setPath(target, field, value);
        if (!S.scan) setDirty();
        if (field === 'autoLock' || field === 'building') renderDrawer();
    });

    document.addEventListener('mouseover', (e) => {
        if (!S.open || !S.scan) return;
        const row = e.target.closest('[data-scan]');
        const index = row ? Number(row.dataset.scan) + 1 : 0;
        if (index !== S.scan.hover) {
            S.scan.hover = index;
            nui('console:scanFocus', { index });
        }
    });

    document.addEventListener('keydown', (e) => {
        if (!S.open) return;
        if (S.modal && S.modal.onKey) S.modal.onKey(e);
        if (e.key !== 'Escape') return;
        if (S.modal) { closeModal(); return; }
        close();
    });

    function ensureMap() {
        if (S.map) { setTimeout(() => S.map.invalidate(), 50); return; }
        S.map = SatMap.create($('#mapEl'));
    }

    function open(data) {
        const keep = S.dirty && S.draft;
        S.data = data;
        S.data.doors = S.data.doors || [];
        S.data.buildings = S.data.buildings || [];
        S.at = data.me && data.me.at;
        S.open = true;
        $('#console').classList.remove('hidden', 'away');

        if (!keep) {
            S.draft = null;
            S.doorId = null;
            S.dirty = false;
            if (S.building !== null && S.building !== 'none' && !buildingOf(S.building)) S.building = null;
            if (S.building === null && S.at) {
                let best = null;
                let bestDist = 80;
                S.data.buildings.forEach((b) => {
                    const c = middle(inBuilding(b.id));
                    if (!c) return;
                    const dist = Math.hypot(c.x - S.at.x, c.y - S.at.y);
                    if (dist < bestDist) { best = b.id; bestDist = dist; }
                });
                if (best) S.building = best;
            }
        }

        ensureMap();
        render();
        setTimeout(focusMap, 120);
    }

    function close() {
        if (!S.open) return;
        S.open = false;
        closeModal();
        $('#console').classList.add('hidden');
        nui('console:close');
    }

    function hide() {
        $('#console').classList.add('away');
    }

    function show(msg) {
        $('#console').classList.remove('away');
        if (msg && msg.at) S.at = msg.at;
        if (S.map) setTimeout(() => S.map.invalidate(), 50);
    }

    function state(msg) {
        const d = byId(msg.id);
        if (!d) return;
        d.state = msg.locked;
        if (!S.open) return;
        renderSide();
        renderHead();
        renderBody();
        if (S.draft && S.draft.id === d.id) {
            S.draft.state = d.state;
            const typing = document.activeElement && document.activeElement.closest && document.activeElement.closest('#drawer');
            if (!typing) renderDrawer();
        }
        refreshMap();
    }

    return { open, close, hide, show, state, isOpen: () => S.open };
})();
