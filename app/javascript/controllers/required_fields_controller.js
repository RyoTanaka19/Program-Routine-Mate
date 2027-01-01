import { Controller } from '@hotwired/stimulus';

// 必須の欄がすべて入力されるまで、送信ボタンを押せないようにする
export default class extends Controller {
  static targets = ['field', 'submit'];

  connect() {
    this.check();
    // ブラウザが保存した内容を自動で入れるのは、画面が出た少しあとになる
    this.timer = setTimeout(() => this.check(), 500);
  }

  disconnect() {
    clearTimeout(this.timer);
  }

  check() {
    this.submitTarget.disabled = !this.fieldTargets.every(
      (field) => this.filled(field) || this.autofilled(field)
    );
  }

  filled(field) {
    return field.type === 'checkbox' ? field.checked : field.value.trim() !== '';
  }

  // 自動で入った内容は、利用者が画面に触れるまで読み取れないことがある
  autofilled(field) {
    try {
      return field.matches(':autofill');
    } catch {
      return false;
    }
  }
}
