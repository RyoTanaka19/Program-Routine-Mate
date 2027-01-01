/* global CalHeatmap */
import { Controller } from '@hotwired/stimulus';

// 記録した日に色がつくカレンダー
export default class extends Controller {
  static targets = ['calendar', 'modal', 'title', 'list'];
  static values = { data: Array };

  connect() {
    this.calendarTarget.innerHTML = ''; // 前に見た画面の控えに残った絵を消す
    this.cal = new CalHeatmap();
    this.cal.on('click', (event, timestamp) => {
      if (timestamp) this.open(new Date(timestamp).toISOString().slice(0, 10));
    });

    const start = new Date();
    start.setMonth(start.getMonth() - 2);

    this.cal.paint({
      itemSelector: this.calendarTarget,
      domain: {
        type: 'month',
        gutter: 4,
        label: { text: 'MMM', textAlign: 'start', position: 'top' },
      },
      subDomain: { type: 'ghDay', radius: 2, width: 11, height: 11, gutter: 4 },
      date: { start },
      range: 12,
      data: {
        source: this.dataValue.map(({ date, total }) => ({
          date: new Date(date).toISOString(),
          total,
        })),
        x: 'date',
        y: 'total',
      },
      scale: {
        color: {
          type: 'linear',
          range: ['#d0f0c0', '#a8e6a2', '#6abf4f', '#337d2b', '#175e17'],
          domain: [0, 0.5, 1, 2, 4],
        },
      },
    });
  }

  disconnect() {
    this.cal.destroy();
  }

  close() {
    this.modalTarget.classList.add('hidden');
  }

  async open(date) {
    const response = await fetch(`/study_logs/logs_by_date?date=${date}`, {
      headers: { Accept: 'application/json' },
    });

    if (response.status === 401) {
      alert('ログインが必要です。ログインページに移動します。');
      window.location.href = '/users/sign_in';
      return;
    }
    if (!response.ok) return;

    const logs = await response.json();
    this.titleTarget.textContent = `${date} の学習記録`;
    this.listTarget.replaceChildren(
      ...(logs.length ? logs.map((log) => this.item(log)) : [this.line('li', 'この日の投稿はありません。')])
    );
    this.modalTarget.classList.remove('hidden');
  }

  item(log) {
    const item = this.line('li', '', 'p-3 border rounded shadow-sm bg-gray-50');
    item.append(
      this.line('div', `${log.study_genre?.name || '未分類'}: ${log.content}`, 'font-bold'),
      this.line('div', log.text || '', 'text-sm text-gray-600 mt-1'),
      this.line('div', `投稿日: ${new Date(log.created_at).toLocaleString()}`, 'text-xs text-gray-400 mt-1')
    );
    return item;
  }

  // 入力された文字は、そのままの文字として出す
  line(tag, text, className = '') {
    const element = document.createElement(tag);
    element.textContent = text;
    element.className = className;
    return element;
  }
}
