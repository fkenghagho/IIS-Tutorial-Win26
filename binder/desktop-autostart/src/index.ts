import {
  ILayoutRestorer,
  JupyterFrontEnd,
  JupyterFrontEndPlugin
} from '@jupyterlab/application';
import { IFrame } from '@jupyterlab/apputils';
import { PageConfig } from '@jupyterlab/coreutils';

const plugin: JupyterFrontEndPlugin<void> = {
  id: 'desktop-autostart:plugin',
  autoStart: true,
  optional: [ILayoutRestorer],
  activate: async (
    app: JupyterFrontEnd,
    restorer: ILayoutRestorer | null
  ): Promise<void> => {
    if (restorer) {
      await restorer.restored;
    }

    const baseUrl = PageConfig.getBaseUrl().replace(/\/?$/, '/');
    const iframe = new IFrame({
      sandbox: [
        'allow-scripts',
        'allow-same-origin',
        'allow-forms',
        'allow-popups',
        'allow-modals'
      ]
    });
    iframe.id = 'desktop-autostart-iframe';
    iframe.title.label = 'Desktop';
    iframe.url = `${baseUrl}desktop/`;

    app.shell.add(iframe, 'right', { rank: 100 });
    app.shell.activateById(iframe.id);
  }
};

export default plugin;
