import { Controller } from '@hotwired/stimulus';

// 目のマークを押すと、入力したパスワードを見せる・隠す
export default class extends Controller {
  static targets = ['input', 'button', 'show', 'hide'];

  toggle() {
    const visible = this.inputTarget.type === 'password';
    this.inputTarget.type = visible ? 'text' : 'password';
    this.showTarget.classList.toggle('hidden', visible);
    this.hideTarget.classList.toggle('hidden', !visible);
    this.buttonTarget.setAttribute(
      'aria-label',
      visible ? 'パスワードを隠す' : 'パスワードを表示する'
    );
  }
}
