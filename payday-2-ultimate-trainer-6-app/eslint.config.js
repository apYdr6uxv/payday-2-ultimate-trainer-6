const eslint = require("@eslint/js");
const globals = require("globals");
const vue = require("eslint-plugin-vue");

module.exports = [
    {
        ignores: ["dist/**", "node_modules/**"]
    },
    eslint.configs.recommended,
    ...vue.configs["flat/recommended"],
    {
        files: ["src/**/*.{js,vue}"],
        languageOptions: {
            ecmaVersion: "latest",
            sourceType: "module",
            globals: globals.browser
        },
        rules: {
            "vue/html-indent": "off",
            "vue/max-attributes-per-line": "off",
            "vue/require-default-prop": "off",
            "vue/singleline-html-element-content-newline": "off",
            "no-unused-vars": "off"
        }
    },
    {
        files: ["*.{js,cjs}", "vite.config.js"],
        languageOptions: {
            globals: globals.node
        }
    }
];
