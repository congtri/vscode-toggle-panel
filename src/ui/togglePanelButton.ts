import * as vscode from 'vscode';

const CONFIGURATION_SECTION = 'togglePanel';
const SHOW_SETTING = `${CONFIGURATION_SECTION}.show`;
const PRIORITY_SETTING = `${CONFIGURATION_SECTION}.priority`;
const DEFAULT_PRIORITY = 100;

function createButton(): vscode.StatusBarItem {
  const configuration = vscode.workspace.getConfiguration(CONFIGURATION_SECTION);
  const item = vscode.window.createStatusBarItem(
    vscode.StatusBarAlignment.Right,
    configuration.get<number>('priority', DEFAULT_PRIORITY)
  );

  item.name = 'Toggle Panel';
  item.text = '$(layout-panel)';
  item.tooltip = 'Toggle Panel';
  item.command = 'workbench.action.togglePanel';

  if (configuration.get<boolean>('show', true)) {
    item.show();
  }

  return item;
}

export function registerTogglePanelButton(context: vscode.ExtensionContext): void {
  let button = createButton();
  context.subscriptions.push(button);

  context.subscriptions.push(
    vscode.workspace.onDidChangeConfiguration((event) => {
      if (
        !event.affectsConfiguration(SHOW_SETTING) &&
        !event.affectsConfiguration(PRIORITY_SETTING)
      ) {
        return;
      }

      button.dispose();
      button = createButton();
      context.subscriptions.push(button);
    })
  );
}
