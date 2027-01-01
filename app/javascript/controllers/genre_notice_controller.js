import { Controller } from '@hotwired/stimulus';

// いつもとちがうジャンルを選んだときに、どのジャンルの記録になるかを知らせる
export default class extends Controller {
  static targets = ['select', 'message'];
  static values = { usual: Number, text: String };

  connect() {
    this.check();
  }

  check() {
    const selected = this.selectTarget.selectedOptions[0];
    const different = selected && Number(selected.value) !== this.usualValue;
    this.messageTarget.textContent = different ? this.textValue.replace('{genre}', () => selected.text) : '';
    this.messageTarget.classList.toggle('hidden', !different);
  }
}
