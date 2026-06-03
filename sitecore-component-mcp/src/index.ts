#!/usr/bin/env node

import { Server } from '@modelcontextprotocol/sdk/server/index.js';
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import {
  CallToolRequestSchema,
  ListToolsRequestSchema,
} from '@modelcontextprotocol/sdk/types.js';
import { spawn } from 'child_process';
import { z } from 'zod';
import { fileURLToPath } from 'url';
import { dirname, resolve, isAbsolute } from 'path';
import { promises as fs } from 'fs';

// Get the directory of the current module
const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

// Define the path to the PowerShell scripts directory (absolute path)
const POWERSHELL_SCRIPTS_DIR = resolve(__dirname, '../../generate-component');

/**
 * Execute a PowerShell script and return the output
 */
async function executePowerShellScript(
  scriptPath: string,
  args: string[]
): Promise<{ stdout: string; stderr: string; exitCode: number }> {
  return new Promise((promiseResolve, promiseReject) => {
    const fullScriptPath = resolve(POWERSHELL_SCRIPTS_DIR, scriptPath);
    // Use 'powershell' instead of 'pwsh' for Windows PowerShell compatibility
    const pwshProcess = spawn('powershell.exe', ['-ExecutionPolicy', 'Bypass', '-File', fullScriptPath, ...args], {
      cwd: POWERSHELL_SCRIPTS_DIR,
      shell: false,
    });

    let stdout = '';
    let stderr = '';

    pwshProcess.stdout.on('data', (data) => {
      stdout += data.toString();
    });

    pwshProcess.stderr.on('data', (data) => {
      stderr += data.toString();
    });

    pwshProcess.on('close', (code) => {
      promiseResolve({
        stdout,
        stderr,
        exitCode: code ?? 0,
      });
    });

    pwshProcess.on('error', (error) => {
      promiseReject(error);
    });
  });
}

// Create the MCP server
const server = new Server(
  {
    name: 'sitecore-component-generator',
    version: '1.0.0',
  },
  {
    capabilities: {
      tools: {},
    },
  }
);

// Register the list tools handler
server.setRequestHandler(ListToolsRequestSchema, async () => {
  return {
    tools: [
      {
        name: 'generate_component',
        description:
          'Generate a complete Sitecore component (TSX + Stories + Sitecore items) from a JSON schema',
        inputSchema: {
          type: 'object',
          properties: {
            componentName: {
              type: 'string',
              description: 'Name of the component (e.g., "HeroBanner", "ContactUs")',
            },
            jsonPath: {
              type: 'string',
              description: 'Path to the JSON schema file defining the component',
            },
            skipNextjs: {
              type: 'boolean',
              description: 'Skip generating Next.js TSX component',
              default: false,
            },
            skipStories: {
              type: 'boolean',
              description: 'Skip generating Storybook stories',
              default: false,
            },
            skipSitecore: {
              type: 'boolean',
              description: 'Skip deploying to Sitecore',
              default: false,
            },
            pull: {
              type: 'boolean',
              description: 'Pull Sitecore items back to local repo after deployment',
              default: false,
            },
            overwriteExisting: {
              type: 'boolean',
              description: 'Overwrite existing files if they exist',
              default: false,
            },
          },
          required: ['componentName', 'jsonPath'],
        },
      },
      {
        name: 'figma_to_component',
        description:
          'Convert a Figma-exported JSON (local) into a component schema and generate TSX + Stories',
        inputSchema: {
          type: 'object',
          properties: {
            componentName: { type: 'string', description: 'Name of the component to create' },
            figmaJsonPath: {
              type: 'string',
              description:
                'Path to a local Figma-exported JSON file. The tool will read this and attempt to convert it into the component schema.',
            },
            overwriteExisting: { type: 'boolean', description: 'Overwrite existing files', default: false },
          },
          required: ['componentName', 'figmaJsonPath'],
        },
      },
      {
        name: 'generate_from_stories',
        description:
          'Generate Sitecore items from an existing Storybook stories file',
        inputSchema: {
          type: 'object',
          properties: {
            storiesFile: {
              type: 'string',
              description:
                'Path to the Storybook file (e.g., "./Hero.stories.tsx")',
            },
            pull: {
              type: 'boolean',
              description: 'Pull Sitecore items back to local repo after deployment',
              default: false,
            },
          },
          required: ['storiesFile'],
        },
      },
      {
        name: 'generate_tsx_only',
        description: 'Generate only the Next.js TSX component file',
        inputSchema: {
          type: 'object',
          properties: {
            componentName: {
              type: 'string',
              description: 'Name of the component',
            },
            jsonPath: {
              type: 'string',
              description: 'Path to the JSON schema file',
            },
            overwriteExisting: {
              type: 'boolean',
              description: 'Overwrite existing files',
              default: false,
            },
          },
          required: ['componentName', 'jsonPath'],
        },
      },
      {
        name: 'generate_stories_only',
        description: 'Generate only Storybook story files',
        inputSchema: {
          type: 'object',
          properties: {
            componentName: {
              type: 'string',
              description: 'Name of the component',
            },
            jsonPath: {
              type: 'string',
              description: 'Path to the JSON schema file',
            },
            overwriteExisting: {
              type: 'boolean',
              description: 'Overwrite existing files',
              default: false,
            },
          },
          required: ['componentName', 'jsonPath'],
        },
      },
      {
        name: 'deploy_to_sitecore',
        description: 'Deploy component items to Sitecore XM Cloud',
        inputSchema: {
          type: 'object',
          properties: {
            componentName: {
              type: 'string',
              description: 'Name of the component',
            },
            jsonPath: {
              type: 'string',
              description: 'Path to the JSON schema file',
            },
            pull: {
              type: 'boolean',
              description: 'Pull items back after deployment',
              default: false,
            },
          },
          required: ['componentName', 'jsonPath'],
        },
      },
      {
        name: 'pull_sitecore_items',
        description: 'Pull Sitecore items back to local repository',
        inputSchema: {
          type: 'object',
          properties: {
            moduleName: {
              type: 'string',
              description: 'Name of the module/component',
            },
            includePlaceholders: {
              type: 'boolean',
              description: 'Include placeholder items in the pull',
              default: false,
            },
          },
          required: ['moduleName'],
        },
      },
    ],
  };
});

// Register the call tool handler
server.setRequestHandler(CallToolRequestSchema, async (request) => {
  const { name, arguments: args } = request.params;

  try {
    let scriptPath: string;
    let scriptArgs: string[] = [];

    switch (name) {
      case 'generate_component': {
        const componentArgs = args as any;
        scriptPath = './GenerateComponent.ps1';
        scriptArgs = [
          '-ComponentName',
          String(componentArgs.componentName),
          '-ComponentJsonPath',
          String(componentArgs.jsonPath),
        ];
        if (componentArgs.skipNextjs) scriptArgs.push('-SkipNextjs');
        if (componentArgs.skipStories) scriptArgs.push('-SkipStories');
        if (componentArgs.skipSitecore) scriptArgs.push('-SkipSitecore');
        if (componentArgs.pull) scriptArgs.push('-Pull');
        if (componentArgs.overwriteExisting) scriptArgs.push('-OverwriteExisting');
        break;
      }

    // Handle figma -> component conversion (runs a small converter then calls GenerateComponent.ps1)
    if (name === 'figma_to_component') {
      const figmaArgs = args as any;
      const componentName = String(figmaArgs.componentName);
      const figmaJsonPath = String(figmaArgs.figmaJsonPath);

      // Resolve path: if absolute, use as-is, otherwise relative to repo root (one level up from scripts dir)
      const resolvedFigmaPath = isAbsolute(figmaJsonPath)
        ? figmaJsonPath
        : resolve(POWERSHELL_SCRIPTS_DIR, figmaJsonPath);

      try {
        const figmaRaw = await fs.readFile(resolvedFigmaPath, { encoding: 'utf8' });
        const figmaJson = JSON.parse(figmaRaw);

        // Minimal converter: attempt to extract simple text/image/link fields from the Figma JSON structure
        function convert(figma: any) {
          const result: any = { fields: [], placeholders: [], otherTemplates: [] };

          // If there's a components map, iterate it
          const components = figma.components || [];

          if (Array.isArray(components) && components.length > 0) {
            // take the first component as the target
            const comp = components[0];
            if (comp && comp.children) {
              for (const child of comp.children) {
                const label = child.name || child.id || 'Field';
                // naive type detection from node type or name
                let type = 'SingleLineText';
                const lname = label.toLowerCase();
                if (lname.includes('image') || child.type === 'IMAGE') type = 'ImageField';
                else if (lname.includes('body') || child.type === 'TEXT' && (child.characters || '').includes('\n')) type = 'RichText';
                else if (lname.includes('link')) type = 'LinkField';
                else if (lname.includes('checkbox') || lname === 'boo') type = 'Checkbox';

                result.fields.push({ label, type });
              }
            }
          } else if (figma.document && figma.document.children) {
            // search for a node matching the componentName
            const queue = [...figma.document.children];
            while (queue.length > 0) {
              const node = queue.shift();
              if (!node) continue;
              if (node.name === componentName || node.type === 'COMPONENT') {
                if (node.children) {
                  for (const child of node.children) {
                    const label = child.name || child.id || 'Field';
                    result.fields.push({ label, type: 'SingleLineText' });
                  }
                }
                break;
              }
              if (node.children) queue.push(...node.children);
            }
          }

          // fallback: if no fields found, add a Title field
          if (result.fields.length === 0) {
            result.fields.push({ label: 'Title', type: 'SingleLineText' });
          }

          return result;
        }

        const compSchema = convert(figmaJson);

        const outFileName = `${componentName}-from-figma.json`;
        const outPath = resolve(POWERSHELL_SCRIPTS_DIR, outFileName);
        await fs.writeFile(outPath, JSON.stringify(compSchema, null, 2), { encoding: 'utf8' });

        // Now call the existing generator to produce TSX + Stories (skip sitecore)
        const scriptPathF = './GenerateComponent.ps1';
        const scriptArgsF = ['-ComponentName', componentName, '-ComponentJsonPath', outFileName, '-SkipSitecore'];
        if (figmaArgs.overwriteExisting) scriptArgsF.push('-OverwriteExisting');

        const result = await executePowerShellScript(scriptPathF, scriptArgsF);

        if (result.exitCode !== 0) {
          return {
            content: [
              {
                type: 'text',
                text: `Error executing PowerShell script after conversion:\n\nSTDOUT:\n${result.stdout}\n\nSTDERR:\n${result.stderr}\n\nExit Code: ${result.exitCode}`,
              },
            ],
            isError: true,
          };
        }

        return {
          content: [
            {
              type: 'text',
              text: `✅ Successfully converted Figma JSON and executed generator\n\nConversion output path: ${outPath}\n\nGenerator output:\n${result.stdout}${result.stderr ? `\n\nWarnings:\n${result.stderr}` : ''}`,
            },
          ],
        };
      } catch (err: any) {
        return {
          content: [
            {
              type: 'text',
              text: `Error converting Figma JSON: ${err?.message || String(err)}`,
            },
          ],
          isError: true,
        };
      }
    }

      case 'generate_from_stories': {
        const storiesArgs = args as any;
        scriptPath = './GenerateSCComponentFromStories.ps1';
        scriptArgs = ['-StoriesFile', String(storiesArgs.storiesFile)];
        if (storiesArgs.pull) scriptArgs.push('-Pull');
        break;
      }

      case 'generate_tsx_only': {
        const tsxArgs = args as any;
        scriptPath = './GenerateComponent.ps1';
        scriptArgs = [
          '-ComponentName',
          String(tsxArgs.componentName),
          '-ComponentJsonPath',
          String(tsxArgs.jsonPath),
          '-SkipStories',
          '-SkipSitecore',
        ];
        if (tsxArgs.overwriteExisting) scriptArgs.push('-OverwriteExisting');
        break;
      }

      case 'generate_stories_only': {
        const storiesOnlyArgs = args as any;
        scriptPath = './GenerateComponent.ps1';
        scriptArgs = [
          '-ComponentName',
          String(storiesOnlyArgs.componentName),
          '-ComponentJsonPath',
          String(storiesOnlyArgs.jsonPath),
          '-SkipNextjs',
          '-SkipSitecore',
        ];
        if (storiesOnlyArgs.overwriteExisting) scriptArgs.push('-OverwriteExisting');
        break;
      }

      case 'deploy_to_sitecore': {
        const deployArgs = args as any;
        scriptPath = './GenerateComponent.ps1';
        scriptArgs = [
          '-ComponentName',
          String(deployArgs.componentName),
          '-ComponentJsonPath',
          String(deployArgs.jsonPath),
          '-SkipNextjs',
          '-SkipStories',
        ];
        if (deployArgs.pull) scriptArgs.push('-Pull');
        break;
      }

      case 'pull_sitecore_items': {
        const pullArgs = args as any;
        scriptPath = './pull-items.ps1';
        const repoRoot = '..';
        const modulePath = `${repoRoot}\\authoring\\items\\Feature\\${String(pullArgs.moduleName)}`;
        scriptArgs = [
          '-ModuleName',
          String(pullArgs.moduleName),
          '-ModulePath',
          modulePath,
          '-IncludePlaceholders',
          pullArgs.includePlaceholders ? '$true' : '$false',
        ];
        break;
      }

      default:
        throw new Error(`Unknown tool: ${name}`);
    }

    const result = await executePowerShellScript(scriptPath, scriptArgs);

    if (result.exitCode !== 0) {
      return {
        content: [
          {
            type: 'text',
            text: `Error executing PowerShell script:\n\nSTDOUT:\n${result.stdout}\n\nSTDERR:\n${result.stderr}\n\nExit Code: ${result.exitCode}`,
          },
        ],
        isError: true,
      };
    }

    return {
      content: [
        {
          type: 'text',
          text: `✅ Successfully executed ${name}\n\nOutput:\n${result.stdout}${
            result.stderr ? `\n\nWarnings/Info:\n${result.stderr}` : ''
          }`,
        },
      ],
    };
  } catch (error) {
    return {
      content: [
        {
          type: 'text',
          text: `Error: ${error instanceof Error ? error.message : String(error)}`,
        },
      ],
      isError: true,
    };
  }
});

// Start the server
async function main() {
  const transport = new StdioServerTransport();
  await server.connect(transport);
  console.error('Sitecore Component MCP Server running on stdio');
}

main().catch((error) => {
  console.error('Fatal error:', error);
  process.exit(1);
});
