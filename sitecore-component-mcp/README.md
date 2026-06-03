# Sitecore Component MCP Server

A Model Context Protocol (MCP) server that exposes Sitecore component generation PowerShell scripts as AI-accessible tools. This server enables AI assistants like Claude to help generate and manage Sitecore XM Cloud components.

## Features

This MCP server provides 7 tools that wrap PowerShell scripts for component generation and Sitecore deployment:

1. **generate_component** - Generate complete component (TSX + Stories + Sitecore items)
2. **generate_from_stories** - Reverse engineer component from existing Storybook stories
3. **generate_tsx_only** - Generate only the React/TSX component file
4. **generate_stories_only** - Generate only the Storybook stories file
5. **deploy_to_sitecore** - Deploy component to Sitecore (templates + rendering + placeholder)
6. **pull_sitecore_items** - Pull/sync Sitecore items from the server
7. **generate_component_from_figma** - 🆕 Generate component from Figma design with Sitecore fields

## Prerequisites

- **Node.js** v18 or higher
- **PowerShell** 7+ (for executing PowerShell scripts)
- **Sitecore CLI** installed globally: `npm install -g @sitecore-content-sdk/cli`
- **Sitecore credentials** configured in `.sitecore/user.json` (for deployment tools)
- **PowerShell scripts** located in `../generate-component/` directory relative to this project

## Installation

1. Install dependencies:
   ```bash
   npm install
   ```

2. Build the TypeScript project:
   ```bash
   npm run build
   ```

The compiled JavaScript will be in the `dist/` directory.

## Configuration

### Claude Desktop

Add this server to your Claude Desktop configuration file:

**Windows**: `%APPDATA%\Claude\claude_desktop_config.json`  
**macOS**: `~/Library/Application Support/Claude/claude_desktop_config.json`

```json
{
  "mcpServers": {
    "sitecore-component": {
      "command": "node",
      "args": [
          "<REPO_ROOT>/sitecore-component-mcp/dist/index.js"
        ]
    }
  }
}
```

### VS Code (Copilot)

Add this server to your VS Code MCP configuration:

**Windows**: `%APPDATA%\Code\User\globalStorage\github.copilot\mcp.json`  
**macOS**: `~/Library/Application Support/Code/User/globalStorage/github.copilot/mcp.json`

```json
{
  "servers": {
    "sitecore-component": {
      "command": "node",
      "args": [
          "<REPO_ROOT>/sitecore-component-mcp/dist/index.js"
        ]

  **Note**: Replace <REPO_ROOT> with the absolute path to this repository on your machine. For example on Windows:

  ```text
  C:\Users\YourUser\www\WTBEI-EXPO2030-Sitecore
  ```

  Or, if your tool supports environment or workspace variables, expand them to the absolute path (for example `${workspaceFolder}/sitecore-component-mcp/dist/index.js` when supported).
    }
  }
}
```

**Important**: After adding the configuration, restart Claude Desktop or VS Code to load the MCP server.

## Usage

Once configured, you can ask your AI assistant to:

- "Generate a new Sitecore component called 'HeroSection' using the schema in data.json"
- "Create Storybook stories for the Navigation component"
- "Deploy the HeaderBanner component to Sitecore"
- "Pull the latest items from Sitecore for the expo2030.feature.renderings module"

The AI will invoke the appropriate MCP tool, which executes the corresponding PowerShell script and returns the output.

## Tool Schemas

### generate_component
```typescript
{
  componentName: string;      // Name of the component (PascalCase)
  jsonPath: string;           // Path to JSON schema file
  skipNextjs?: boolean;       // Skip TSX generation
  skipStories?: boolean;      // Skip Stories generation
  skipSitecore?: boolean;     // Skip Sitecore deployment
  pull?: boolean;             // Pull items after deployment
  overwriteExisting?: boolean; // Overwrite existing files
}
```

### generate_from_stories
```typescript
{
  storiesFile: string;  // Path to .stories.tsx file
  pull?: boolean;       // Pull items after deployment
}
```

### generate_tsx_only
```typescript
{
  componentName: string;
  jsonPath: string;
  overwriteExisting?: boolean;
}
```

### generate_stories_only
```typescript
{
  componentName: string;
  jsonPath: string;
  overwriteExisting?: boolean;
}
```

### deploy_to_sitecore
```typescript
{
  componentName: string;
  jsonPath: string;
  pull?: boolean;
}
```

### pull_sitecore_items
```typescript
{
  moduleName: string;           // Sitecore module name
  includePlaceholders: boolean; // Include placeholder settings
}
```

### generate_component_from_figma
```typescript
{
  componentName: string;        // Name of the component
  figmaCodePath: string;        // Path to file with Figma React code
  jsonPath: string;             // Path to JSON schema with Sitecore fields
  overwriteExisting?: boolean;  // Overwrite existing files
}
```

## Development

### Project Structure
```
sitecore-component-mcp/
├── src/
│   └── index.ts              # Main MCP server implementation
├── dist/                     # Compiled JavaScript (generated)
├── package.json
├── tsconfig.json
└── README.md
```

### Scripts
- `npm run build` - Compile TypeScript to JavaScript
- `npm run prepare` - Runs automatically during npm install

### Debugging

To test the MCP server locally, you can use the [MCP Inspector](https://github.com/modelcontextprotocol/inspector):

```bash
npx @modelcontextprotocol/inspector node dist/index.js
```

This opens a web interface where you can manually invoke tools and inspect their responses.

## Architecture

The MCP server:
1. **Listens** for tool requests via stdio transport (stdin/stdout)
2. **Validates** tool names and arguments using Zod schemas
3. **Executes** PowerShell scripts using Node.js `child_process.spawn()`
4. **Captures** stdout and stderr from PowerShell execution
5. **Returns** formatted results with isError flag and output content

All PowerShell scripts are executed with:
- Working directory: `../generate-component/`
- Shell: `pwsh` (PowerShell 7+)
- Encoding: UTF-8

## Troubleshooting

### Server not appearing in Claude Desktop
- Check that the path to `dist/index.js` is correct (use absolute paths)
- Verify the configuration file syntax (valid JSON)
- Restart Claude Desktop after editing the config

### PowerShell execution errors
- Ensure PowerShell 7+ is installed: `pwsh --version`
- Verify PowerShell scripts exist in `../generate-component/`
- Check Sitecore credentials in `.sitecore/user.json`

### TypeScript compilation errors
- Run `npm install` to ensure all dependencies are installed
- Check that TypeScript version is ^5.6.0

## Related Documentation

- [Model Context Protocol Specification](https://spec.modelcontextprotocol.io/)
- [MCP TypeScript SDK](https://github.com/modelcontextprotocol/typescript-sdk)
- [Sitecore Content SDK](https://doc.sitecore.com/xmc/en/developers/xm-cloud/sitecore-content-sdk.html)

## License

This project is part of the WTBEI-EXPO2030-Sitecore workspace.
