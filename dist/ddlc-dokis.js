// Copied by generate.sh from src/dokis.js — do not edit
// The club on a page: the four girls walk along the foot of a band, hop when the pointer
// catches one, and hop by themselves now and then. The stylesheet beside this file, ddlc-dokis.css,
// carries the frames and the whole motion, hover included, so a row a page writes out by hand
// needs no script at all. This script does the two things a sheet cannot: it gives each girl a
// moment of her own in the round, and it holds a hop to its end after the pointer leaves, which a
// hover rule alone would cut short.
//
// A page links the sheet and leaves an empty container:
//
//   <link rel="stylesheet" href="ddlc-dokis.css">
//   <div data-ddlc-dokis></div>
//   <script type="module">
//     import { mountDokis } from "./ddlc-dokis.js"
//     mountDokis()
//   </script>
//
// Without the script the container can be written out by hand, one element per girl with <i>
// inside it, and the sheet gives it the walk, the idle hops and the hop on hover

export const GIRLS = ['sayori', 'monika', 'natsuki', 'yuri']

// A duration in milliseconds, from a declaration such as 670ms or 42s
function ms(value) {
  const text = value.trim()
  const number = parseFloat(text)
  if (!Number.isFinite(number)) return 0
  return text.endsWith('ms') ? number : number * 1000
}

// How long a round lasts and where each girl's own hop sits in it. The sheet spaces the four
// evenly; the script keeps those slots and moves each girl within a sixteenth of the round on
// either side, so the four never hop together and none waits a whole round for her turn
function moments(container, count) {
  const round = ms(getComputedStyle(container).getPropertyValue('--ddlc-sticker-round'))
  if (round <= 0) return []
  const slot = round / count
  const sway = round / 16
  return Array.from({ length: count }, (_, index) => slot * index + (Math.random() * 2 - 1) * sway)
}

// One girl in her place. A hop that is already playing is not started again: the pointer
// entering her during one leaves the class where it is, and the hop finishes
function girl(place, name, at, hop) {
  const host = document.createElement('span')
  host.className = 'ddlc-doki'
  host.dataset.girl = name
  host.style.setProperty('--ddlc-i', String(place))
  host.setAttribute('aria-hidden', 'true')
  if (at !== undefined) host.style.setProperty('--ddlc-hop-at', `${(at / 1000).toFixed(2)}s`)
  host.append(document.createElement('i'))

  let caught = 0
  host.addEventListener('pointerenter', () => {
    if (caught) return
    host.classList.add('is-caught')
    caught = setTimeout(() => {
      caught = 0
      host.classList.remove('is-caught')
    }, hop)
  })
  return host
}

// Every container under root, or root itself when root is one. Returns the containers it filled,
// and destroy empties them again
export function mountDokis(root = document, { girls = GIRLS } = {}) {
  const containers = root.matches?.('[data-ddlc-dokis]')
    ? [root]
    : [...root.querySelectorAll('[data-ddlc-dokis]')]
  for (const container of containers) {
    const at = moments(container, girls.length)
    const hop = ms(getComputedStyle(container).getPropertyValue('--ddlc-sticker-hop'))
    container.replaceChildren(...girls.map((name, index) => girl(index, name, at[index], hop)))
  }
  return {
    containers,
    destroy() {
      for (const container of containers) container.replaceChildren()
    },
  }
}
