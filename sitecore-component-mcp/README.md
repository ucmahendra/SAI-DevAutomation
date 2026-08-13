# Sitecore Component MCP Server

A Model Context Protocol (MCP) server that exposes Sitecore component generation PowerShell scripts as AI-accessible tools. This server enables AI assistants (such as Claude Desktop, VS Code Copilot, Cursor, and Antigravity) to automatically generate Next.js TSX components, Storybook stories, and Sitecore XM Cloud items (Templates, Renderings, Placeholders).

---

## 📋 Features

The MCP server exposes 7 primary tools that wrap the underlying PowerShell automation scripts:

1. **`generate_component`** – Generate a complete component (Next.js TSX + Storybook + Sitecore templates/renderings).
2. **`figma_to_component`** / **`generate_component_from_figma`** – Convert local Figma JSON exports into a component schema and generate TSX + Storybook + Sitecore items (Templates, Renderings, Placeholders).
3. **`generate_from_stories`** – Reverse-engineer Sitecore items directly from existing Storybook `.stories.tsx` files.
4. **`generate_tsx_only`** – Generate only the Next.js/React TSX component file.
5. **`generate_stories_only`** – Generate only the Storybook stories file.
6. **`deploy_to_sitecore`** – Deploy component items directly to Sitecore via Authoring GraphQL API.
7. **`pull_sitecore_items`** – Pull/sync deployed Sitecore items back to the local repository using Sitecore CLI.


---

## 🛠️ Prerequisites

Before setting up the MCP server, ensure you have the following installed and configured:

1. **Node.js**: v18.0.0 or higher (`node -v`)
2. **PowerShell**: Windows PowerShell or PowerShell 7+ (`powershell -version` or `pwsh -version`)
3. **Sitecore CLI** (Global):
   ```bash
   npm install -g @sitecore-content-sdk/cli
   ```
4. **Sitecore Credentials**: Ensure Sitecore CLI is logged in or user credentials exist in `.sitecore/user.json`.
5. **Directory Structure**: Ensure the `generate-component` directory exists adjacent to `sitecore-component-mcp` (`../generate-component`).

---

## 🚀 Quick Start: Installation & Setup

### Step 1: Install Dependencies

Navigate to the `sitecore-component-mcp` directory and install npm packages:

```bash
cd sitecore-component-mcp
npm install
```

### Step 2: Build the MCP Server

Compile the TypeScript source code to JavaScript:

```bash
npm run build
```

This compiles `src/index.ts` into `dist/index.js`.

---

## ⚙️ Client Configuration

Add the server entry to your preferred AI assistant configuration file. Make sure to replace `<REPO_ROOT>` with the absolute path to this repository on your machine (e.g. `C:\Projects\SAI-DevAutomation-1`).

### 1. Claude Desktop

Configuration file path:
* **Windows**: `%APPDATA%\Claude\claude_desktop_config.json`
* **macOS**: `~/Library/Application Support/Claude/claude_desktop_config.json`

```json
{
  "mcpServers": {
    "sitecore-component": {
      "command": "node",
      "args": [
        "C:/Projects/SAI-DevAutomation-1/sitecore-component-mcp/dist/index.js"
      ]
    }
  }
}
```

### 2. VS Code (GitHub Copilot / MCP Extensions)

Configuration file path:
* **Windows**: `%APPDATA%\Code\User\globalStorage\github.copilot\mcp.json`
* **macOS**: `~/Library/Application Support/Code/User/globalStorage/github.copilot/mcp.json`

```json
{
  "servers": {
    "sitecore-component": {
      "command": "node",
      "args": [
        "C:/Projects/SAI-DevAutomation-1/sitecore-component-mcp/dist/index.js"
      ]
    }
  }
}
```

### 3. Cursor IDE

1. Open **Cursor Settings** -> **Features** -> **MCP**.
2. Click **+ Add New MCP Server**.
3. Set **Name**: `sitecore-component`
4. Set **Type**: `command`
5. Set **Command**: `node C:/Projects/SAI-DevAutomation-1/sitecore-component-mcp/dist/index.js`

> ⚠️ **Note**: After updating configuration, restart your AI Desktop App or IDE to load the new tools.

---

## 🧪 Testing & Debugging (MCP Inspector)

You can run and test the server interactively without launching an AI client using the official `@modelcontextprotocol/inspector`:

```bash
# Run from sitecore-component-mcp directory
npx @modelcontextprotocol/inspector node dist/index.js
```

This launches a local web UI (usually at `http://localhost:5173`) where you can inspect available tools, send input payloads, and view stdout/stderr logs.

---

## 💡 Example AI Prompts

Once configured, you can prompt your AI assistant using natural language:

* **Generate Complete Component**:
  > "Generate a Sitecore component named 'HeroSection' using the JSON schema at `../generate-component/data.json`."

* **Generate TSX Component Only**:
  > "Generate only the Next.js TSX component for 'ContactUs' from `./schema.json`."

* **Deploy to Sitecore**:
  > "Deploy the 'PromoBanner' component templates and rendering to Sitecore."

* **Pull Items**:
  > "Pull the latest Sitecore items for the Feature module."

---

## 🛠️ Tool Specifications

### `generate_component`
```typescript
{
  componentName: string;       // Name of component in PascalCase (e.g. "HeroBanner")
  jsonPath: string;            // Path to JSON schema file
  skipNextjs?: boolean;        // Skip generating TSX file
  skipStories?: boolean;       // Skip generating Storybook stories
  skipSitecore?: boolean;      // Skip deploying items to Sitecore
  pull?: boolean;              // Pull items back to local repository after deploy
  overwriteExisting?: boolean; // Overwrite existing files
}
```

### `figma_to_component` / `generate_component_from_figma`
```typescript
{
  componentName: string;       // Name of component in PascalCase (e.g. "ArticleCard")
  figmaJsonPath: string;       // Path to local Figma-exported JSON file
  skipNextjs?: boolean;        // Skip generating TSX file
  skipStories?: boolean;       // Skip generating Storybook stories
  skipSitecore?: boolean;      // Skip deploying items to Sitecore
  useDev?: boolean;            // Use Sitecore Dev environment
  pull?: boolean;              // Pull items back to local repository after deploy
  overwriteExisting?: boolean; // Overwrite existing files
}
```


### `generate_tsx_only`
```typescript
{
  componentName: string;
  jsonPath: string;
  overwriteExisting?: boolean;
}
```

### `generate_stories_only`
```typescript
{
  componentName: string;
  jsonPath: string;
  overwriteExisting?: boolean;
}
```

### `deploy_to_sitecore`
```typescript
{
  componentName: string;
  jsonPath: string;
  pull?: boolean;
}
```

### `pull_sitecore_items`
```typescript
{
  moduleName: string;           // Sitecore module name
  includePlaceholders: boolean; // Include placeholder items
}
```

---

## 📁 Repository Structure

```text
SAI-DevAutomation-1/
├── generate-component/       # PowerShell automation scripts
│   ├── GenerateComponent.ps1
│   ├── generate-tsx.ps1
│   ├── generate-stories.ps1
│   ├── deploy-items.ps1
│   ├── deploy-templates.ps1
│   ├── deploy-rendering.ps1
│   ├── deploy-placeholders.ps1
│   └── pull-items.ps1
└── sitecore-component-mcp/   # Model Context Protocol Server
    ├── src/
    │   └── index.ts          # Server entry point & tool handlers
    ├── dist/                 # Compiled JS output (after npm run build)
    ├── package.json
    ├── tsconfig.json
    └── README.md
```

---

## ❓ Troubleshooting

### 1. Server Not Detected in AI Client
* Verify that `dist/index.js` exists. If not, run `npm run build`.
* Double-check that absolute paths are used in the config file.
* Check JSON syntax in your client configuration file.

### 2. PowerShell Script Execution Errors
* Ensure PowerShell execution policy allows running scripts:
  ```powershell
  Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
  ```
* Verify Sitecore credentials exist in `.sitecore/user.json`.

### 3. Modifying Code / Rebuilding
* If you edit `src/index.ts`, always run `npm run build` so the changes take effect in `dist/index.js`.

