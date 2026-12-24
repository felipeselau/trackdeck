const text = JSON.parse(document.getElementById("text").textContent)
const calm = matchMedia("(prefers-reduced-motion: reduce)").matches
const clamp = (value, low, high) => Math.min(high, Math.max(low, value))
const wait = seconds => new Promise(done => setTimeout(done, seconds * 1000))

const icons = {
  brightness: '<circle cx="12" cy="12" r="3.6"/><path d="M12 3v2M12 19v2M3 12h2M19 12h2M5.6 5.6 7 7M17 17l1.4 1.4M5.6 18.4 7 17M17 7l1.4-1.4"/>',
  volume: '<path d="M4 9.6v4.8h3l4.4 3.6V6L7 9.6zM15 9.4a4 4 0 0 1 0 5.2M17.8 6.8a8 8 0 0 1 0 10.4"/>',
  previous: '<path d="M18.5 6v12L8 12zM5.5 6v12"/>',
  play: '<path d="M4 6v12l9-6zM16.5 6.5v11M20 6.5v11"/>',
  next: '<path d="M5.5 6v12L16 12zM18.5 6v12"/>',
  zoom: '<circle cx="10.5" cy="10.5" r="6"/><path d="m15 15 5 5M8 10.5h5M10.5 8v5"/>',
  scroll: '<path d="M12 4v16M8 8l4-4 4 4M8 16l4 4 4-4"/>',
  tabs: '<path d="M4 9.5h16M4 6.5h7l1.5 3M4 6.5v11h16v-8"/>',
  seek: '<path d="M4 7v10l7-5zM12.5 7v10l7-5z"/>',
  undo: '<path d="M8.5 5 4.5 9l4 4M4.5 9H14a5 5 0 0 1 0 10h-3"/>',
  back: '<path d="m14.5 5-7 7 7 7"/>',
  forward: '<path d="m9.5 5 7 7-7 7"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  reopen: '<path d="M5 12a7 7 0 1 0 2.2-5.1L5 9M5 4.5V9h4.500"/>',
  arrows: '<path d="M8 19V5M4.500 8.500 8 5l3.500 3.500M16 5v14M12.500 15.500 16 19l3.500-3.500"/>',
  lock: '<rect x="5.500" y="11" width="13" height="8.500" rx="2"/><path d="M8.500 11V8a3.500 3.500 0 0 1 7 0v3"/>',
  camera: '<path d="M4 8h3.500L9 5.500h6L16.500 8H20v11H4z"/><circle cx="12" cy="13" r="3.200"/>',
  link: '<path d="M10 14a4 4 0 0 0 5.700 0l3-3A4 4 0 0 0 13 5.300l-1 1M14 10a4 4 0 0 0-5.700 0l-3 3a4 4 0 0 0 5.700 5.700l1-1"/>',
  keyboard: '<rect x="3" y="6" width="18" height="12" rx="2.500"/><path d="M7 10h.01M11 10h.01M15 10h.01M8 14h8"/>',
  text: '<path d="M5 7V5h14v2M12 5v14M9 19h6"/>',
  check: '<path d="m5 12.500 4.500 4.500L19 7.500"/>',
}
const icon = name => `<svg class="icon" viewBox="0 0 24 24" aria-hidden="true">${icons[name]}</svg>`

const curve = (count, at) => Array.from({ length: count }, (_, i) => at(i / (count - 1)))
const line = corners => corners.slice(1).flatMap((end, i) => curve(18, t => [corners[i][0] + (end[0] - corners[i][0]) * t, corners[i][1] + (end[1] - corners[i][1]) * t]))
const shapes = {
  infinity: curve(72, t => { const a = Math.PI / 2 + t * 2 * Math.PI; const d = 1 + Math.sin(a) ** 2; return [0.5 + 0.46 * Math.cos(a) / d, 0.5 + 0.62 * Math.sin(a) * Math.cos(a) / d] }),
  circle: curve(60, t => [0.5 + 0.4 * Math.sin(t * 2 * Math.PI), 0.5 - 0.4 * Math.cos(t * 2 * Math.PI)]),
  arrow: line([[0.14, 0.16], [0.88, 0.5], [0.14, 0.84]]),
  letter: line([[0.12, 0.86], [0.26, 0.14], [0.5, 0.62], [0.74, 0.14], [0.88, 0.86]]),
}
const path = (points, width = 100, height = 100) => points.map(([x, y], i) => `${i ? "L" : "M"}${(x * width).toFixed(1)} ${(y * height).toFixed(1)}`).join("")
const drawing = name => `<svg viewBox="0 0 100 100" aria-hidden="true"><path d="${path(shapes[name])}"/></svg>`

function even(points, count = 48) {
  const lengths = [0]
  for (let i = 1; i < points.length; i++) lengths.push(lengths[i - 1] + Math.hypot(points[i][0] - points[i - 1][0], points[i][1] - points[i - 1][1]))
  const total = lengths.at(-1)
  let i = 1
  const spread = curve(count, t => {
    while (i < points.length - 1 && lengths[i] < t * total) i++
    const part = clamp((t * total - lengths[i - 1]) / (lengths[i] - lengths[i - 1] || 1), 0, 1)
    return [0, 1].map(axis => points[i - 1][axis] + (points[i][axis] - points[i - 1][axis]) * part)
  })
  const low = [0, 1].map(axis => Math.min(...spread.map(p => p[axis])))
  const high = [0, 1].map(axis => Math.max(...spread.map(p => p[axis])))
  const side = Math.max(high[0] - low[0], high[1] - low[1]) || 1
  return spread.map(p => [0, 1].map(axis => (p[axis] - (low[axis] + high[axis]) / 2) / side))
}

function recognise(points) {
  const drawn = even(points)
  let best = { name: null, score: Infinity }
  for (const name of Object.keys(shapes)) {
    const loops = name === "circle" || name === "infinity"
    for (const taught of [even(shapes[name]), even([...shapes[name]].reverse())]) {
      for (let shift = 0; shift < (loops ? 48 : 1); shift += 3) {
        for (const turn of [-0.24, -0.12, 0, 0.12, 0.24]) {
          const score = drawn.reduce((sum, [x, y], i) => {
            const [a, b] = taught[(i + shift) % 48]
            return sum + Math.hypot(x * Math.cos(turn) - y * Math.sin(turn) - a, x * Math.sin(turn) + y * Math.cos(turn) - b)
          }, 0) / 48
          if (score < best.score) best = { name, score }
        }
      }
    }
  }
  return best.score < 0.13 ? best.name : null
}

function read(canvas, points) {
  const box = canvas.getBoundingClientRect()
  const real = points.map(([x, y]) => [x * box.width, y * box.height])
  const reach = Math.max(...[0, 1].map(axis => Math.max(...real.map(p => p[axis])) - Math.min(...real.map(p => p[axis]))))
  return points.length < 6 || reach < 30 ? undefined : recognise(real)
}

function strokes(canvas, { begin, draw, done, cancel }) {
  let stroke
  const local = event => {
    const box = canvas.getBoundingClientRect()
    return [clamp((event.clientX - box.left) / box.width, 0, 1), clamp((event.clientY - box.top) / box.height, 0, 1)]
  }
  canvas.addEventListener("pointerdown", event => {
    begin()
    canvas.setPointerCapture(event.pointerId)
    stroke = [local(event)]
  })
  canvas.addEventListener("pointermove", event => {
    if (!stroke) return
    stroke.push(local(event))
    draw(stroke)
  })
  canvas.addEventListener("pointerup", () => { if (stroke) done(stroke); stroke = null })
  canvas.addEventListener("pointercancel", () => { stroke = null; cancel() })
}

function place(node, x, y, width, height, pad) {
  const gap = 0.018
  const tall = gap * 1.62
  Object.assign(node.style, {
    left: `${(x + gap / 2) * 100}%`, top: `${(y + tall / 2) * 100}%`,
    width: `${(width - gap) * 100}%`, height: `${(height - tall) * 100}%`,
  })
  pad.append(node)
  return node
}

function build(holder, layout, isLive) {
  const node = (tag, kind, html) => Object.assign(document.createElement(tag), { className: `piece ${kind}`, innerHTML: html })
  holder.replaceChildren()
  const bottom = layout.bottom ? 0.16 : 0
  const slider = (edge, [name, level]) => {
    const flat = edge === "bottom"
    const piece = node("div", `slider${flat ? " flat" : ""}`, ["face", "face over"].map(kind => `<div class="${kind}" aria-hidden="true"><span class="name">${text.names[name]}</span>${icon(name)}</div>`).join(""))
    piece.dataset.name = name
    piece.style.setProperty("--at", level ?? 0)
    if (isLive) for (const [key, value] of Object.entries({ role: "slider", tabindex: 0, "aria-label": text.names[name], "aria-orientation": "vertical", "aria-valuemin": 0, "aria-valuemax": 100, "aria-valuenow": Math.round(level * 100) })) piece.setAttribute(key, value)
    return flat ? place(piece, 0.12, 0.84, 0.76, 0.16, holder) : place(piece, edge === "left" ? 0 : 0.88, 0, 0.12, 1, holder)
  }
  const left = slider("left", layout.left)
  const buttons = layout.buttons.map((name, i) => {
    const width = 0.76 / layout.buttons.length
    const known = icons[name]
    const label = known ? text.names[name] : name
    const piece = node(isLive ? "button" : "div", "", known ? `${icon(name)}<span class="text">${label}</span>` : `${icon("keyboard")}<span class="combo${name.length > 2 ? " long" : ""}">${name}</span>`)
    piece.style.borderRadius = "999px"
    if (isLive) piece.type = "button", piece.setAttribute("aria-label", label)
    piece.dataset.name = label
    return place(piece, 0.12 + i * width, 0, width, 0.24, holder)
  })
  const inside = isLive
    ? `<div class="shapes">${Object.keys(shapes).map(name => `<div>${drawing(name)}${text.shapes[name][0]}</div>`).join("")}</div><svg class="ink" aria-hidden="true"><path/></svg><div class="readout"></div>`
    : `<span class="rest soft">${text.drawHere}</span>`
  const canvas = place(node("div", "canvas", inside), 0.12, 0.24, 0.76, 0.76 - bottom, holder)
  const right = slider("right", layout.right)
  if (layout.bottom) slider("bottom", layout.bottom)
  return { left, right, buttons, canvas }
}

function hero() {
  const scene = document.querySelector(".hero")
  const pad = scene.querySelector(".pad")
  const key = scene.querySelector("button.cap")
  const pieces = pad.querySelector(".pieces")
  const finger = pad.querySelector(".finger")
  const { left, right, buttons, canvas } = build(pieces, { left: ["brightness", 0.8], right: ["volume", 0.44], buttons: ["previous", "play", "next"] }, true)
  const ink = canvas.querySelector(".ink path")
  const readout = canvas.querySelector(".readout")
  const status = scene.querySelector(".said")
  let isTaken = false
  let isKeyHeld = false
  let clearing

  const hold = isHeld => {
    scene.dataset.held = isHeld
    key.setAttribute("aria-pressed", isHeld)
    pieces.inert = !isHeld
    if (!isHeld) {
      isKeyHeld = false
      clear()
    }
  }
  const release = () => { if (isKeyHeld) hold(false) }
  const say = words => { if (isTaken) status.textContent = words }
  const clear = () => {
    clearTimeout(clearing)
    canvas.classList.remove("busy", "told", "wrong")
    ink.setAttribute("d", "")
  }
  const tell = (value, name, isWord) => {
    clearTimeout(clearing)
    canvas.classList.add("busy", "told")
    readout.innerHTML = `<b${isWord ? ' class="word"' : ""}></b><span></span>`
    readout.firstChild.textContent = value
    readout.lastChild.textContent = name
  }
  const later = () => { clearTimeout(clearing); clearing = setTimeout(clear, 1100) }
  const touch = (x, y) => {
    finger.style.left = `${x * 100}%`
    finger.style.top = `${y * 100}%`
    finger.classList.add("on")
  }
  const lift = () => finger.classList.remove("on")
  const set = (slider, level) => {
    const value = clamp(Math.round(level * 16) / 16, 0, 1)
    slider.level = value
    slider.style.setProperty("--at", value)
    slider.setAttribute("aria-valuenow", Math.round(value * 100))
    if (slider === left) scene.style.setProperty("--dim", ((1 - value) * 0.3).toFixed(3))
    return value
  }
  const slide = (slider, level) => {
    slider.classList.add("live")
    tell(`${Math.round(set(slider, level) * 100)}%`, slider.getAttribute("aria-label"))
  }
  const rest = slider => { slider.classList.remove("live"); later() }
  const fire = button => {
    clear()
    const before = button.innerHTML
    if (button.classList.contains("fired")) return
    button.classList.add("fired")
    button.innerHTML = icon("check")
    tell(button.dataset.name, "", true)
    say(button.dataset.name)
    later()
    setTimeout(() => { button.classList.remove("fired"); button.innerHTML = before }, 700)
  }
  const draw = points => {
    const box = canvas.getBoundingClientRect()
    canvas.classList.add("busy")
    ink.setAttribute("d", path(points, box.width, box.height))
  }
  const finish = points => {
    const name = read(canvas, points)
    if (name === undefined) return clear()
    if (name) {
      ink.setAttribute("d", "")
      tell(text.shapes[name][0], text.shapes[name][1], true)
      say(text.shapes[name].join(", "))
    } else {
      canvas.classList.add("wrong")
      tell(text.unclear[0], text.unclear[1], true)
      say(text.unclear.join(". "))
    }
    later()
  }
  const take = () => { isTaken = true; lift() }

  set(left, 0.8)
  set(right, 0.44)

  for (const slider of [left, right]) {
    let start
    slider.addEventListener("pointerdown", event => {
      take()
      slider.setPointerCapture(event.pointerId)
      start = { y: event.clientY, level: slider.level }
      slide(slider, slider.level)
    })
    slider.addEventListener("pointermove", event => {
      if (start) slide(slider, start.level + (start.y - event.clientY) / (slider.clientHeight * 0.8))
    })
    for (const end of ["pointerup", "pointercancel"]) slider.addEventListener(end, () => { if (start) rest(slider); start = null })
    slider.addEventListener("keydown", event => {
      const step = { ArrowUp: 1, ArrowRight: 1, ArrowDown: -1, ArrowLeft: -1, Home: -16, End: 16 }[event.key]
      if (!step) return
      event.preventDefault()
      take()
      slide(slider, slider.level + step / 16)
      rest(slider)
    })
  }
  buttons.forEach(button => button.addEventListener("click", () => { take(); fire(button) }))

  strokes(canvas, { begin: () => { take(); clear() }, draw, done: finish, cancel: clear })

  key.addEventListener("click", () => { take(); hold(scene.dataset.held !== "true") })
  pad.querySelector(".slab").addEventListener("click", () => { take(); hold(true) })
  addEventListener("keydown", event => { if (event.code === "MetaRight" && !event.repeat) { take(); hold(true); isKeyHeld = true } })
  addEventListener("keyup", event => { if (event.code === "MetaRight") hold(false) })
  addEventListener("blur", release)
  document.addEventListener("visibilitychange", () => { if (document.hidden) release() })

  const run = async (seconds, at) => {
    const start = performance.now()
    while (!isTaken) {
      const t = clamp((performance.now() - start) / (seconds * 1000), 0, 1)
      at(t * t * (3 - 2 * t))
      if (t === 1) return
      await new Promise(requestAnimationFrame)
    }
  }
  const steps = [
    async () => { await wait(1.1); if (!isTaken) hold(true); await wait(0.7) },
    async () => { await run(1.3, t => { touch(0.06, 0.34 + 0.3 * Math.sin(t * Math.PI)); slide(left, 0.8 - 0.5 * Math.sin(t * Math.PI)) }); rest(left); lift(); await wait(0.9) },
    async () => { touch(0.5, 0.12); await wait(0.4); if (!isTaken) fire(buttons[1]); lift(); await wait(1.5) },
    async () => {
      const points = shapes.infinity.map(([x, y]) => [0.5 + (x - 0.5) * 0.42, 0.5 + (y - 0.5) * 0.7])
      await run(1.6, t => {
        const drawn = points.slice(0, Math.max(2, Math.round(t * points.length)))
        const [x, y] = drawn.at(-1)
        touch(0.12 + x * 0.76, 0.24 + y * 0.76)
        draw(drawn)
      })
      if (!isTaken) finish(points)
      lift()
    },
    async () => { await wait(2); if (!isTaken) hold(false) },
  ]
  hold(calm)
  if (!calm) (async () => { for (const step of steps) if (!isTaken) await step() })()
}

function apps() {
  const pieces = document.querySelector(".apps .pieces")
  const layouts = {
    safari: { left: ["zoom"], right: ["scroll"], bottom: ["tabs"], buttons: ["back", "forward", "plus", "reopen", "⇧⌘\\", "⇧⌘R"] },
    music: { left: ["brightness", 0.8], right: ["volume", 0.44], bottom: ["seek"], buttons: ["previous", "play", "next", "⌘L", "⌥⌘U"] },
    figma: { left: ["undo"], right: ["zoom"], buttons: ["V", "F", "R", "T", "⇧A", "⌥⌘K", "⇧1", "⇧2"] },
    vscode: { left: ["undo"], right: ["scroll"], bottom: ["tabs"], buttons: ["⌘P", "⇧⌘P", "⇧⌘F", "⌘/", "F12", "⌘B"] },
    terminal: { left: ["zoom"], right: ["scroll"], bottom: ["arrows"], buttons: ["⌃C", "⌃R", "⌘K", "plus", "⌘D"] },
  }
  const note = document.querySelector(".note")
  const show = name => {
    const layout = layouts[name]
    build(pieces, layout, false)
    if (!calm) pieces.animate([{ transform: "scale(0.94)" }, { transform: "none" }], { duration: 180, easing: "cubic-bezier(0.2, 0.9, 0.3, 1)" })
    note.textContent = text.notes[name]
  }
  document.querySelectorAll(".pick input").forEach(input => input.addEventListener("change", () => show(input.value)))
  show(document.querySelector(".pick input:checked").value)
}

function tasks() {
  const section = document.querySelector(".tasks")
  const find = kind => section.querySelector(kind)
  const screen = find(".screen")
  const result = find(".result")
  const strip = find(".strip")
  const paper = find(".paper")
  const ink = paper.querySelector(".ink path")
  const typed = find(".letter p")
  let tab = 0
  let settling, typing, drying

  find(".tabs").innerHTML = text.tabs.map(([name]) => `<span>${name}</span>`).join("")
  find(".locked").innerHTML = icon("lock")
  strip.innerHTML = text.tabs.map(() => "<i></i>").join("")

  const show = (state, words, stays) => {
    clearTimeout(settling)
    screen.dataset.now = state
    result.textContent = words
    if (!stays) settling = setTimeout(() => { screen.dataset.now = "" }, 2600)
  }
  const open = index => {
    tab = (index + text.tabs.length) % text.tabs.length
    for (const row of [find(".tabs"), strip]) [...row.children].forEach((node, i) => node.classList.toggle("on", i === tab))
    find(".sheet b").textContent = text.tabs[tab][1]
    find(".sheet").dataset.tab = tab
    strip.setAttribute("aria-valuenow", tab + 1)
    strip.setAttribute("aria-valuetext", text.tabs[tab][0])
  }
  const turn = index => { open(index); show("", text.does.tab.replace("#", text.tabs[tab][0]), true) }
  const run = {
    reply: () => {
      clearInterval(typing)
      show("letter", text.does.reply, true)
      let count = calm ? text.reply.length : 0
      typed.textContent = text.reply.slice(0, count)
      typing = setInterval(() => {
        typed.textContent = text.reply.slice(0, ++count)
        if (count >= text.reply.length) clearInterval(typing)
      }, 24)
    },
    shot: () => show("shot", text.does.shot),
    lock: () => show("lock", text.does.lock),
    infinity: () => show("mission", text.does.mission),
    circle: () => run.lock(),
    arrow: () => turn(tab + 1),
    letter: () => show("mail", text.does.mail, true),
  }

  let start
  strip.addEventListener("pointerdown", event => {
    strip.setPointerCapture(event.pointerId)
    start = { x: event.clientX, tab }
    strip.classList.add("live")
  })
  strip.addEventListener("pointermove", event => {
    if (!start) return
    const next = clamp(start.tab + Math.round((event.clientX - start.x) / (strip.clientWidth / 5)), 0, text.tabs.length - 1)
    if (next !== tab) turn(next)
  })
  strip.addEventListener("pointerup", event => {
    if (start && start.tab === tab && Math.abs(event.clientX - start.x) < 6) {
      const box = strip.getBoundingClientRect()
      turn(clamp(Math.floor((event.clientX - box.left) / box.width * text.tabs.length), 0, text.tabs.length - 1))
    }
  })
  for (const end of ["pointerup", "pointercancel"]) strip.addEventListener(end, () => { start = null; strip.classList.remove("live") })
  strip.addEventListener("keydown", event => {
    const step = { ArrowRight: 1, ArrowUp: 1, ArrowLeft: -1, ArrowDown: -1, Home: -9, End: 9 }[event.key]
    if (!step) return
    event.preventDefault()
    turn(clamp(tab + step, 0, text.tabs.length - 1))
  })

  const symbols = { reply: "text", shot: "camera", lock: "lock" }
  for (const [name, label] of Object.entries(text.buttons)) {
    const button = Object.assign(document.createElement("button"), { type: "button", innerHTML: `${icon(symbols[name])}<span>${label}</span>` })
    button.addEventListener("click", () => run[name]())
    find(".row").append(button)
  }

  const draw = points => {
    const box = paper.getBoundingClientRect()
    ink.setAttribute("d", path(points, box.width, box.height))
  }
  const clear = () => {
    clearTimeout(drying)
    paper.classList.remove("busy", "wrong")
    ink.setAttribute("d", "")
  }
  const dry = () => { clearTimeout(drying); drying = setTimeout(clear, 1200) }
  strokes(paper, {
    begin: () => { clear(); paper.classList.add("busy") },
    draw,
    cancel: clear,
    done: points => {
      const name = read(paper, points)
      if (name === undefined) return clear()
      if (name) run[name]()
      else {
        paper.classList.add("wrong")
        result.textContent = text.unclear.join(". ")
      }
      dry()
    },
  })
  for (const name of Object.keys(shapes)) {
    const button = Object.assign(document.createElement("button"), { type: "button", innerHTML: `${drawing(name)}<span>${text.shapes[name][1]}</span>` })
    button.setAttribute("aria-label", text.shapes[name].join(": "))
    button.addEventListener("click", () => {
      clear()
      paper.classList.add("busy")
      const { width, height } = paper.getBoundingClientRect()
      const side = height * 0.8
      draw(shapes[name].map(([x, y]) => [0.5 + (x - 0.5) * side / width, 0.5 + (y - 0.5) * side / height]))
      run[name]()
      dry()
    })
    find(".strokes").append(button)
  }
  open(0)
}

function download() {
  const links = document.querySelectorAll(".act")
  const isMobile = /iPhone|iPad|Android/.test(navigator.userAgent) || (/Macintosh/.test(navigator.userAgent) && navigator.maxTouchPoints > 1)
  if (!isMobile) {
    const started = document.querySelector(".started")
    links.forEach(link => link.addEventListener("click", () => {
      started.textContent = started.dataset.words
      const title = document.querySelector("#install h2")
      title.scrollIntoView({ behavior: calm ? "auto" : "smooth", block: "center" })
      title.focus({ preventScroll: true })
    }))
    return
  }
  document.documentElement.classList.add("handheld")
  const url = document.querySelector("link[rel=canonical]").href
  links.forEach(link => {
    const button = Object.assign(document.createElement("button"), { type: "button", className: "act", textContent: text.send })
    button.addEventListener("click", async () => {
      if (navigator.share) return navigator.share({ title: text.shareTitle, url }).catch(() => {})
      const words = await navigator.clipboard.writeText(url).then(() => text.copied, () => url)
      const sent = button.parentElement.querySelector("[role=status]")
      sent.textContent = words
    })
    link.replaceWith(button)
  })
}

hero()
tasks()
apps()
download()
