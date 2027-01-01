import { Controller } from '@hotwired/stimulus';

// もう一度試せるまでの残り時間を減らして見せ、0になったら案内を消す
export default class extends Controller {
  static targets = ['time'];
  static values = { seconds: Number };

  connect() {
    this.endsAt = Date.now() + this.secondsValue * 1000;
    this.timer = setInterval(() => this.show(), 1000);
  }

  disconnect() {
    clearInterval(this.timer);
  }

  show() {
    const left = Math.ceil((this.endsAt - Date.now()) / 1000);
    if (left <= 0) {
      this.element.remove();
      return;
    }
    this.timeTarget.textContent =
      left <= 60 ? `${left}秒` : `${Math.ceil(left / 60)}分`;
  }
}
