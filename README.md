# AutoTyper — Gemini CLI + BrowserMCP Solver for takeUforward

A lightweight, GitHub-ready Windows toolkit that lets you use **Google Gemini CLI** (free tier or Google AI Plus) with **BrowserMCP** to read coding problems from the active Chrome tab on **takeUforward** (or similar platforms that block copy-paste), write the optimal solution matching the starter template, and type it character-by-character using keyboard input.

> **Important:** Gemini is explicitly instructed to **stop before clicking Submit** so you always review the code and submit it yourself.

## Workflow

1. You log in manually to takeUforward in Google Chrome and open a problem page.
2. You click **Connect** in the BrowserMCP extension on that tab.
3. Gemini CLI reads the problem statement, constraints, and starter code directly via BrowserMCP.
4. Gemini writes the optimal C++ / Java / Python solution matching the starter template.
5. Gemini types the solution using keyboard input (no `Ctrl+V` / clipboard paste), or you can use `autotype.py` as a fallback.
6. Gemini stops before clicking **Submit** — you review and click Submit yourself.

## Prerequisites

- **Windows 10 / 11** with PowerShell
- **Node.js LTS** (includes `npm` and `npx`) — [Download Node.js](https://nodejs.org/)
- **Google Chrome**
- **Python 3.x** *(optional, only needed for the fallback `autotype.py` script)* — [Download Python](https://www.python.org/downloads/)

## Quick Start (3 Minutes)

### 1. Clone this repository

```powershell
git clone https://github.com/ebhuvanpatel/autotyper.git
cd autotyper
```

### 2. Run the one-click setup script

```powershell
.\setup.ps1
```

If PowerShell blocks script execution, run this once for your user and retry:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
.\setup.ps1
```

To skip installing the optional Python fallback dependencies:

```powershell
.\setup.ps1 -SkipPython
```

`setup.ps1` will:
- Verify Node.js and npm are installed
- Install `@google/gemini-cli` globally and verify `gemini --version`
- Safely create or update `%USERPROFILE%\.gemini\settings.json` (preserving existing keys) with the `browsermcp` MCP server
- Validate `%USERPROFILE%\.gemini\settings.json` is valid JSON
- Install `pyautogui` and `pyperclip` from `requirements.txt` (if Python is available)

### 3. Install the BrowserMCP Chrome Extension

Install the **BrowserMCP** extension from the Chrome Web Store and pin it to your Chrome toolbar.

### 4. Log in to Gemini CLI

Open a new PowerShell window and run:

```powershell
gemini
```

On first launch, sign in with your **Google account** (works with the free tier / Google AI Plus).  
Alternatively, you can set a free `GEMINI_API_KEY` environment variable from Google AI Studio before running `gemini`.

### 5. Connect BrowserMCP to your problem tab

1. Log in manually to **takeUforward** in Chrome and open any coding problem.
2. Select your preferred language (C++, Java, or Python) in the editor.
3. Click the **BrowserMCP** extension icon and click **Connect** on that active tab.

### 6. Run the prompt

Inside your `gemini` CLI session:
1. Run `/mcp` to verify `browsermcp` shows up as connected.
2. Copy the contents of [`prompt.txt`](prompt.txt) and paste it into `gemini`.
3. Watch Gemini read the problem, solve it, and type the code into the editor.

### 7. Review and click Submit

Gemini will stop before clicking **Submit**. Review the code, optionally run sample tests, and click **Submit** manually.

## One-Click Usage

After initial setup, you can skip pasting `prompt.txt` every time:

1. **Open takeUforward in Chrome** and click **BrowserMCP -> Connect** on the problem tab.
2. **Double-click `TUF AutoSolver`** on your Desktop (or run [`run.bat`](run.bat) inside this folder). It automatically loads `prompt.txt` and launches `gemini -i` in interactive mode.
3. **Approve the tool prompt if asked**, let Gemini type the solution into the editor, and **click Submit manually**.

> To create the Desktop shortcut on another PC, run this once in PowerShell from the repo folder:
> ```powershell
> $s = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'TUF AutoSolver.lnk'))
> $s.TargetPath = (Resolve-Path ".\run.bat").Path
> $s.WorkingDirectory = (Get-Location).Path
> $s.Save()
> ```

## Fallback Auto-Typer (`autotype.py`)

If a web editor's auto-indent or keyboard handling breaks formatting during MCP typing:

1. Copy the clean solution to your clipboard.
2. Run:

```powershell
python autotype.py
```

3. Within **5 seconds**, click inside the code editor.
4. `autotype.py` types the clipboard text character-by-character using keyboard events.

Useful options:

```powershell
# Strip leading whitespace on lines after line 1 (fixes doubled auto-indent)
python autotype.py --strip-indent

# Adjust wait delay (seconds) and typing interval (seconds per character)
python autotype.py --delay 7 --interval 0.02
```

**Emergency stop:** Move your mouse cursor to the **top-left corner** of your screen (PyAutoGUI fail-safe) or press `Ctrl+C` in the terminal.

## Repository Structure

```text
autotyper/
├── setup.ps1          # One-click Windows installer & BrowserMCP configurer
├── run.bat            # One-click launcher (runs gemini -i with prompt.txt)
├── autotype.py        # Fallback clipboard-to-keyboard auto-typer
├── requirements.txt   # Python dependencies (pyautogui, pyperclip)
├── prompt.txt         # Ready-to-paste prompt for Gemini CLI
├── README.md          # Setup and usage guide
└── .gitignore         # Prevents committing keys, tokens, or local settings
```

## Troubleshooting

### `/mcp` does not show `browsermcp`
- Open `%USERPROFILE%\.gemini\settings.json` and confirm it contains:
  ```json
  {
    "mcpServers": {
      "browsermcp": {
        "command": "npx",
        "args": ["-y", "@browsermcp/mcp@latest"]
      }
    }
  }
  ```
- Restart your terminal and relaunch `gemini`.
- Make sure the BrowserMCP Chrome extension is installed and **Connect** is clicked on the active tab.
- Test that `npx -y @browsermcp/mcp@latest` can run (requires internet access the first time).

### Auto-indent or auto-closing braces break the code
- Monaco/CodeMirror editors automatically insert indentation after pressing `Enter` and auto-close `{`, `(`, `[`, and quotes.
- Use the fallback script with `--strip-indent`:
  ```powershell
  python autotype.py --strip-indent
  ```
- If characters are dropped, slow down typing with `--interval 0.03`.
- If the editor's auto-close feature duplicates `}` or `)`, temporarily toggle off auto-closing brackets in the editor settings (if available) or delete the extra trailing braces before clicking Submit.

### `gemini` is not recognized after running `setup.ps1`
- Close and reopen PowerShell so the updated `PATH` loads.
- Check where npm installs global binaries with `npm prefix -g` and ensure that folder is in your Windows user `PATH`.

### PowerShell says "running scripts is disabled on this system"
- Run:
  ```powershell
  Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
  ```
  Then run `.\setup.ps1` again.

### Python dependencies fail to install
- Core Gemini CLI + BrowserMCP setup works without Python.
- For the fallback auto-typer, install Python 3.x from [python.org](https://www.python.org/downloads/) (check **"Add Python to PATH"**) and run:
  ```powershell
  python -m pip install -r requirements.txt
  ```

## Security & Privacy

- `.gitignore` excludes `.env`, `*.key`, `settings.json`, `.gemini/`, and Python cache files so personal tokens and API keys are never committed to GitHub.
- `setup.ps1` modifies only `%USERPROFILE%\.gemini\settings.json` (preserving all existing keys).
- Nothing in this repo stores credentials or auto-submits solutions.
