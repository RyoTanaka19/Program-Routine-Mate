import { Controller } from '@hotwired/stimulus';

// ボタンを押すと、選べる項目を下に出す
export default class extends Controller {
  static targets = ['button', 'menu'];

  toggle() {
    this.show(this.menuTarget.classList.contains('hidden'));
  }

  close() {
    this.show(false);
  }

  closeOutside(event) {
    if (!this.element.contains(event.target)) this.close();
  }

  show(open) {
    // 中を選んでいる途中で閉じたら、ボタンに戻す（キーボードで使う人が、今の場所を見失わないように）
    if (!open && this.menuTarget.contains(document.activeElement)) this.buttonTarget.focus();
    this.menuTarget.classList.toggle('hidden', !open);
    this.buttonTarget.setAttribute('aria-expanded', open);
  }
}
