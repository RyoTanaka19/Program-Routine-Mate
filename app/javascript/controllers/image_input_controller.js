import { Controller } from '@hotwired/stimulus';

// 画像を1枚選ぶ欄。押すか、画像をドラッグして入れる
// 外すときは画面から消すだけで、保存した画像は「保存する」を押したときにサーバーで消す
export default class extends Controller {
  static targets = ['input', 'remove', 'empty', 'chosen', 'preview', 'error', 'submit'];
  static values = { types: Array, typeNames: String, maxBytes: Number, saved: Boolean };

  connect() {
    this.file = null;
    this.allowSubmit(false); // 何も変えていないうちは、保存できない
  }

  disconnect() {
    this.releasePreview();
  }

  choose() {
    this.select(this.inputTarget.files[0]);
  }

  dragOver(event) {
    event.preventDefault();
    this.highlight(event.currentTarget, true);
  }

  dragLeave(event) {
    this.highlight(event.currentTarget, false);
  }

  drop(event) {
    event.preventDefault();
    this.highlight(event.currentTarget, false);
    this.select(event.dataTransfer.files[0]);
  }

  clear() {
    this.file = null;
    this.syncInput();
    this.showError('');
    this.removeTarget.value = '1';
    this.chosenTarget.classList.add('hidden');
    this.emptyTarget.classList.remove('hidden');
    this.allowSubmit(this.savedValue); // 保存した画像がなければ、消すものもない
    this.inputTarget.focus();
  }

  select(file) {
    const error = file && this.problem(file);
    if (!file || error) {
      this.syncInput(); // 前に選んだ画像に戻す
      if (error) this.showError(error);
      return;
    }

    this.file = file;
    this.syncInput();
    this.showError('');
    this.removeTarget.value = '0';
    this.releasePreview();
    this.url = URL.createObjectURL(file);
    this.previewTarget.src = this.url;
    this.emptyTarget.classList.add('hidden');
    this.chosenTarget.classList.remove('hidden');
    this.allowSubmit(true);
  }

  problem(file) {
    if (!this.typesValue.includes(file.type)) return `${this.typeNamesValue}の画像を選んでください`;
    if (file.size > this.maxBytesValue) return `${this.maxBytesValue / 1024 / 1024}MBまでの画像を選んでください`;
    return '';
  }

  // 画像だけを変える画面では、変えたときに保存できるようにする（ほかの欄もある画面では、何もしない）
  allowSubmit(allowed) {
    if (this.hasSubmitTarget) this.submitTarget.disabled = !allowed;
  }

  // ドラッグした画像も、ふつうに選んだときと同じように送れるようにする
  syncInput() {
    const transfer = new DataTransfer();
    if (this.file) transfer.items.add(this.file);
    this.inputTarget.files = transfer.files;
  }

  showError(message) {
    this.errorTarget.textContent = message;
  }

  highlight(element, on) {
    element.classList.toggle('bg-green-50', on);
    element.classList.toggle('border-green-600', on);
  }

  releasePreview() {
    if (this.url) URL.revokeObjectURL(this.url);
    this.url = null;
  }
}
