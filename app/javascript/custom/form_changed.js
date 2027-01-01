// 入力欄の内容が、画面を開いたときから変わっているか
export function formChanged(form, ignore = []) {
  if (form.dataset.unsaved) return true; // 保存できずに、入力した内容が残っている
  return [...form.elements].some((field) => {
    if (ignore.includes(field.name)) return false;
    if (/\[remove_\w+\]$/.test(field.name)) return field.value === '1'; // 画像を外した
    if (field.type === 'file') return field.files.length > 0;
    if (field.type === 'hidden' || field.type === 'submit') return false;
    if (field.type === 'select-one') return [...field.options].some((option) => option.defaultSelected && !option.selected);
    return 'defaultValue' in field && field.value !== field.defaultValue;
  });
}
