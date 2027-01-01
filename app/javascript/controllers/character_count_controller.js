import { Controller } from '@hotwired/stimulus';

// 入力した文字数を出す
export default class extends Controller {
  static targets = ['field', 'count'];

  connect() {
    this.update();
  }

  update() {
    this.countTarget.textContent = this.fieldTarget.value.length;
  }
}
