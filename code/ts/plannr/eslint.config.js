import js from "@eslint/js";
import globals from "globals";
import reactHooks from "eslint-plugin-react-hooks";
import reactRefresh from "eslint-plugin-react-refresh";
import tseslint from "typescript-eslint";
import { defineConfig, globalIgnores } from "eslint/config";

export default defineConfig([
  globalIgnores(["dist"]),
  {
    files: ["**/*.{ts,tsx}"],
    extends: [
      js.configs.recommended,
      tseslint.configs.recommended,
      reactHooks.configs.flat.recommended,
      reactRefresh.configs.vite,
    ],
    languageOptions: {
      ecmaVersion: 2020,
      globals: globals.browser,
    },
  },
  // Shadcn/ui and blocks export components + constants (variants, schemas) from the same file
  {
    files: ["src/components/**/*.{ts,tsx}"],
    rules: {
      "react-refresh/only-export-components": "off",
      // TanStack Table's useReactTable is not memoization-friendly; skip is intentional
      "react-hooks/incompatible-library": "off",
    },
  },
]);
