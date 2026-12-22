import QtQml 2.0
import QOwnNotesTypes 1.0

/**
 * This script provides integration for a local Rapid-MLX backend (Apple Silicon only)
 * See: https://github.com/raullenchai/Rapid-MLX
 * Start the server with e.g.: rapid-mlx serve qwen3.5-4b-4bit --port 8000
 * OpenAI-compatible endpoints: /v1/models and /v1/chat/completions
 */
Script {
    property string apiBaseUrl
    property string models

    // register your settings variables so the user can set them in the script settings
    property variant settingsVariables: [
        {
            "identifier": "apiBaseUrl",
            "name": "API base URL",
            "description": "The OpenAI-compatible base URL of the Rapid-MLX server.",
            "type": "string",
            "default": "http://127.0.0.1:8000/v1"
        },
        {
            "identifier": "models",
            "name": "Models",
            "description": "Comma separated list of models to use if no models were found.",
            "type": "string",
            "default": "mlx-community/Qwen3.5-4B-MLX-4bit"
        },
    ]

    function init() {
        const data = script.downloadUrlToString(apiBaseUrl + '/models');

        if (data === '') {
            return;
        }

        let modelNames = [];
        try {
            modelNames = JSON.parse(data).data.map(model => model.id);
        } catch (e) {
            script.log('Rapid-MLX: could not parse the model list: ' + e);
            return;
        }

        if (modelNames.length > 0) {
            models = modelNames.join(',');
        }
    }

    /**
     * This function is called when the OpenAI service config is reloaded
     * It returns a list of objects with config parameters for new OpenAI backends
     */
    function openAiBackendsHook() {
        return [
            {
                "id": "rapid-mlx",
                "name": "Rapid-MLX",
                "baseUrl": apiBaseUrl + '/chat/completions',
                "models": models.split(",")
            },
        ];
    }
}
