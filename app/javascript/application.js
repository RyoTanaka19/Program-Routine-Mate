import { Turbo } from '@hotwired/turbo-rails';

import './controllers';

import './channels';

import './custom/preview_image';

import { confirmDialog } from './custom/dialog';

// 削除や退会の前の確認を、アプリのデザインで出す
Turbo.config.forms.confirm = confirmDialog;
