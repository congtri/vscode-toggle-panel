import * as vscode from 'vscode';
import { registerTogglePanelButton } from './ui/togglePanelButton';

export function activate(context: vscode.ExtensionContext): void {
  registerTogglePanelButton(context);
}

export function deactivate(): void {
  // The Status Bar item and configuration listener are disposed via context.subscriptions.
}
