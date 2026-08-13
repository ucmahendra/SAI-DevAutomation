# Sitecore Component AI Automation Suite

This repository contains an end-to-end AI automation toolchain for generating and deploying Sitecore XM Cloud components, Storybook stories, and Next.js React code.

---

## 📁 Repository Structure & Key File Paths

* **[`.gitignore`](file:///c:/Projects/SAI-DevAutomation-1/.gitignore)** – Git ignore rules for node_modules, build outputs (`dist/`), logs, and secrets.
* **[`generate-component`](file:///c:/Projects/SAI-DevAutomation-1/generate-component)** – PowerShell automation scripts:
  * [`GenerateComponent.ps1`](file:///c:/Projects/SAI-DevAutomation-1/generate-component/GenerateComponent.ps1) – Main orchestration script.
  * [`GenerateComponentFromFigma.ps1`](file:///c:/Projects/SAI-DevAutomation-1/generate-component/GenerateComponentFromFigma.ps1) – End-to-end Figma JSON to Component + Storybook + Sitecore pipeline.
  * [`generate-config-from-figma.ps1`](file:///c:/Projects/SAI-DevAutomation-1/generate-component/generate-config-from-figma.ps1) – Figma JSON schema extractor.
  * [`deploy-items.ps1`](file:///c:/Projects/SAI-DevAutomation-1/generate-component/deploy-items.ps1) – Deploys Sitecore items (Templates, Renderings, Placeholders).
  * [`generate-tsx.ps1`](file:///c:/Projects/SAI-DevAutomation-1/generate-component/generate-tsx.ps1) – Generates Next.js TSX component code.
  * [`generate-stories.ps1`](file:///c:/Projects/SAI-DevAutomation-1/generate-component/generate-stories.ps1) – Generates Storybook stories.

* **[`sitecore-component-mcp`](file:///c:/Projects/SAI-DevAutomation-1/sitecore-component-mcp)** – Model Context Protocol (MCP) server:
  * [`.gitignore`](file:///c:/Projects/SAI-DevAutomation-1/sitecore-component-mcp/.gitignore) – Project-specific git ignore rules.
  * [`src/index.ts`](file:///c:/Projects/SAI-DevAutomation-1/sitecore-component-mcp/src/index.ts) – TypeScript server entry point.
  * [`dist/index.js`](file:///c:/Projects/SAI-DevAutomation-1/sitecore-component-mcp/dist/index.js) – Compiled MCP server executable.
  * [`README.md`](file:///c:/Projects/SAI-DevAutomation-1/sitecore-component-mcp/README.md) – MCP server setup & configuration guide.

---

## ⚡ Quick Start: Running the MCP Server

1. **Install Dependencies**:
   ```bash
   cd sitecore-component-mcp
   npm install
   ```

2. **Build Server**:
   ```bash
   npm run build
   ```

3. **Configure Your AI Assistant**:
   Refer to the detailed setup guide in [**`sitecore-component-mcp/README.md`**](file:///c:/Projects/SAI-DevAutomation-1/sitecore-component-mcp/README.md).

