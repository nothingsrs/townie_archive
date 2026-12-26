import { Controller } from "@hotwired/stimulus"

const AT_ONCE = 4

// Collects a save's photos and puts them in one .zip, all in the browser.
// Photos are already squeezed, so the .zip only stores them, which keeps this short.
export default class extends Controller {
  static targets = [ "button", "status" ]
  static values = { list: String, file: String }

  async download() {
    this.buttonTarget.disabled = true
    try {
      const answer = await fetch(this.listValue, { headers: { Accept: "application/json" } })
      if (!answer.ok || answer.redirected) throw new Error("no list")
      const photos = await answer.json()
      const files = await this.collect(photos)
      if (!files.length) throw new Error("no photos")

      this.save(this.zip(files))
      const missing = photos.length - files.length
      this.say(missing ? `Downloaded ${files.length} of ${photos.length}. The rest didn't load, so try again in a moment.` : `Downloaded ${files.length === 1 ? "1 photo" : `${files.length} photos`}.`)
    } catch {
      this.say("The photos didn't download. Check your connection, then try again.")
    } finally {
      this.buttonTarget.disabled = false
    }
  }

  // A few at a time, leaving out any that don't load
  async collect(photos) {
    const files = []
    const waiting = photos.entries()
    let done = 0
    this.say(`Getting ${photos.length === 1 ? "1 photo" : `${photos.length} photos`}…`)

    const work = async () => {
      for (const [ place, { name, url } ] of waiting) {
        try {
          // "no-store" skips the copy the page already loaded, which browsers won't let a script read
          const answer = await fetch(url, { cache: "no-store" })
          if (answer.ok) files[place] = { name, bytes: new Uint8Array(await answer.arrayBuffer()) }
        } catch { /* counted as missing */ }
        done += 1
        this.say(`Getting photo ${done} of ${photos.length}…`)
      }
    }
    await Promise.all(Array.from({ length: AT_ONCE }, work))
    return files.filter(Boolean)
  }

  // The .zip format: each file after a short header, then a list of where they all are
  zip(files) {
    const parts = [], list = []
    let position = 0

    for (const { name, bytes } of files) {
      const title = new TextEncoder().encode(name)
      const details = [ [ 2, 0x0800 ], [ 2, 0 ], [ 2, 0 ], [ 2, 0x21 ], [ 4, this.checksum(bytes) ], [ 4, bytes.length ], [ 4, bytes.length ], [ 2, title.length ], [ 2, 0 ] ]
      const header = this.numbers([ [ 4, 0x04034b50 ], [ 2, 20 ], ...details ])
      parts.push(header, title, bytes)
      list.push(this.numbers([ [ 4, 0x02014b50 ], [ 2, 20 ], [ 2, 20 ], ...details, [ 2, 0 ], [ 2, 0 ], [ 2, 0 ], [ 4, 0 ], [ 4, position ] ]), title)
      position += header.length + title.length + bytes.length
    }

    const size = list.reduce((total, part) => total + part.length, 0)
    const end = this.numbers([ [ 4, 0x06054b50 ], [ 2, 0 ], [ 2, 0 ], [ 2, files.length ], [ 2, files.length ], [ 4, size ], [ 4, position ], [ 2, 0 ] ])
    return new Blob([ ...parts, ...list, end ], { type: "application/zip" })
  }

  // [ [ 2, 20 ] ] is the number 20 in two bytes, smallest first
  numbers(pairs) {
    return Uint8Array.from(pairs.flatMap(([ size, number ]) => Array.from({ length: size }, (_, byte) => (number >>> (8 * byte)) & 255)))
  }

  // CRC-32, which lets the computer opening the .zip check each file
  checksum(bytes) {
    this.table ||= Uint32Array.from({ length: 256 }, (_, number) => {
      for (let bit = 0; bit < 8; bit++) number = number & 1 ? 0xedb88320 ^ (number >>> 1) : number >>> 1
      return number
    })
    let sum = 0xffffffff
    for (const byte of bytes) sum = this.table[(sum ^ byte) & 255] ^ (sum >>> 8)
    return (sum ^ 0xffffffff) >>> 0
  }

  save(blob) {
    const link = document.createElement("a")
    link.href = URL.createObjectURL(blob)
    link.download = this.fileValue
    link.dataset.turbo = "false"
    document.body.append(link)
    link.click()
    link.remove()
    setTimeout(() => URL.revokeObjectURL(link.href), 60000)
  }

  say(words) {
    this.statusTarget.textContent = words
  }
}
