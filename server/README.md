# NEXORA AI backend (Hugging Face Spaces)

This is a small open-model backend for the first prototype. It uses Qwen2.5-0.5B-Instruct and does not require a paid model API key.

## Deploy
1. Create a new Hugging Face Space.
2. Choose **Docker** as the Space SDK.
3. Upload the files in this folder (`app.py`, `requirements.txt`, `Dockerfile`) to the Space root.
4. Wait for the Space to build and load the model. The first startup can take several minutes.
5. Copy the Space domain, for example `https://YOUR-SPACE-NAME.hf.space`.
6. Open NEXORA AI app settings and paste that domain.

## Important limits
The free CPU tier can be slow, may sleep when inactive, and has limited concurrent usage. This compact model is a functional starter, not ChatGPT-level intelligence. Image and video generation are not included in this first backend. The app has no subscription payments enabled; Pro/Max/Ultra are reserved for a later update.

Do not put private keys or passwords in the app. The current prototype endpoint is public and intended for testing, not production use with sensitive data.
