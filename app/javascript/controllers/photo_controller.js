import { Controller } from "@hotwired/stimulus"

const BIG = 1400  // the longest side, in pixels
const SMALL = 420
const HEAVIEST = 40 * 1024 * 1024 // the biggest file worth trying to open

// The photo pop-up. Shrinks the chosen picture in the browser, shows it, and uploads it when the form is saved.
// Drawing the picture again also leaves out anything hidden in the file, such as where it was taken.
export default class extends Controller {
  static targets = [ "file", "preview", "words", "caption", "image", "small", "submit", "problem", "focus", "across", "down", "x", "y" ]
  static values = { url: String }

  connect() {
    const saved = this.previewTarget.querySelector("img")
    if (saved) this.frame(saved)
  }

  disconnect() {
    if (this.previewUrl) URL.revokeObjectURL(this.previewUrl)
  }

  write() {
    this.wordsTarget.textContent = this.captionTarget.value.trim() || this.wordsTarget.dataset.blank
  }

  async choose() {
    const file = this.fileTarget.files[0]
    if (!file) return

    this.complain("")
    this.imageTarget.value = this.smallTarget.value = ""
    this.copies = null
    this.shrinking = this.shrink(file)
    await this.shrinking
  }

  async shrink(file) {
    if (file.size > HEAVIEST) return this.complain("That file is over 40 MB. Try a smaller one.")

    const address = URL.createObjectURL(file)
    try {
      const picture = new Image()
      picture.src = address
      await picture.decode()

      const big = this.draw(picture, picture.naturalWidth, picture.naturalHeight, BIG)
      const small = this.draw(big, big.width, big.height, SMALL)
      const copies = await Promise.all([ this.jpeg(big), this.jpeg(small) ])
      if (file !== this.fileTarget.files[0]) return // another one was chosen meanwhile

      this.copies = copies
      this.show(copies[0])
    } catch {
      this.complain("We couldn't open that file. Try a JPG or PNG.")
    } finally {
      URL.revokeObjectURL(address)
    }
  }

  draw(source, width, height, longest) {
    const scale = Math.min(1, longest / Math.max(width, height))
    const canvas = document.createElement("canvas")
    canvas.width = Math.max(1, Math.round(width * scale))
    canvas.height = Math.max(1, Math.round(height * scale))

    const context = canvas.getContext("2d")
    context.fillStyle = "#fff" // behind see-through pictures
    context.fillRect(0, 0, canvas.width, canvas.height)
    context.imageSmoothingQuality = "high"
    context.drawImage(source, 0, 0, canvas.width, canvas.height)
    return canvas
  }

  jpeg(canvas) {
    return new Promise((resolve, reject) => {
      canvas.toBlob((blob) => blob ? resolve(new File([ blob ], "photo.jpg", { type: "image/jpeg" })) : reject(), "image/jpeg", 0.82)
    })
  }

  show(file) {
    if (this.previewUrl) URL.revokeObjectURL(this.previewUrl)
    this.previewUrl = URL.createObjectURL(file)
    const picture = new Image()
    picture.src = this.previewUrl
    picture.alt = "The photo you chose"
    picture.className = "photo-picture"
    this.previewTarget.replaceChildren(picture)
    this.xTarget.value = this.yTarget.value = 50
    this.frame(picture)
  }

  // Works out which way the frame crops the picture, and offers to move it that way
  async frame(picture) {
    try { await picture.decode() } catch { return }

    const shape = picture.naturalWidth / picture.naturalHeight
    this.acrossTarget.hidden = shape <= 1.01
    this.downTarget.hidden = shape >= 0.99
    this.focusTarget.hidden = this.acrossTarget.hidden && this.downTarget.hidden
    this.previewTarget.classList.toggle("can-move", !this.focusTarget.hidden)
    this.place()
  }

  place() {
    const picture = this.previewTarget.querySelector("img")
    if (picture) picture.style.objectPosition = `${this.xTarget.value}% ${this.yTarget.value}%`
  }

  grab(event) {
    if (this.focusTarget.hidden) return
    event.preventDefault()
    this.previewTarget.setPointerCapture(event.pointerId)
    this.held = { left: event.clientX, top: event.clientY, x: Number(this.xTarget.value), y: Number(this.yTarget.value) }
  }

  // The picture follows the pointer: 100% is all of the part that's hidden
  drag(event) {
    if (!this.held) return
    const { clientWidth, clientHeight, naturalWidth, naturalHeight } = this.previewTarget.querySelector("img")
    const scale = Math.max(clientWidth / naturalWidth, clientHeight / naturalHeight)
    const move = (start, distance, hidden) => hidden > 1 ? Math.round(Math.min(100, Math.max(0, start - distance / hidden * 100))) : start

    this.xTarget.value = move(this.held.x, event.clientX - this.held.left, naturalWidth * scale - clientWidth)
    this.yTarget.value = move(this.held.y, event.clientY - this.held.top, naturalHeight * scale - clientHeight)
    this.place()
  }

  drop() {
    this.held = null
  }

  // Uploads first, then sends the form for real. Without a new picture, the form is sent as it is.
  async save(event) {
    if (this.busy) return event.preventDefault()
    if (!this.fileTarget.files[0] || this.imageTarget.value) return

    event.preventDefault()
    this.working(true)
    try {
      await this.shrinking
      if (!this.copies) return

      const { DirectUpload } = await import("@rails/activestorage")
      const [ image, small ] = await Promise.all(this.copies.map((file) => this.upload(DirectUpload, file)))
      this.imageTarget.value = image
      this.smallTarget.value = small
    } catch (error) {
      this.complain(this.reason(String(error)))
    } finally {
      this.working(false)
    }

    if (this.imageTarget.value && this.element.isConnected) this.element.requestSubmit()
  }

  upload(DirectUpload, file) {
    return new Promise((resolve, reject) => {
      new DirectUpload(file, this.urlValue).create((error, blob) => error ? reject(error) : resolve(blob.signed_id))
    })
  }

  reason(error) {
    if (error.includes("429")) return "That's a lot of photos in a short time. Wait 10 minutes, then try again."
    if (error.includes("401")) return "You've been signed out. Sign in again, then add the photo."
    return "The photo didn't upload. Check your connection, then try again."
  }

  working(busy) {
    this.busy = busy
    this.submitTarget.disabled = busy
    this.label ||= this.submitTarget.value
    this.submitTarget.value = busy ? "Uploading…" : this.label
  }

  complain(problem) {
    this.problemTarget.hidden = !problem
    this.problemTarget.firstElementChild.textContent = problem
  }
}
