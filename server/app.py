import os
import torch
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from transformers import AutoTokenizer, AutoModelForCausalLM

MODEL_ID = os.getenv("MODEL_ID", "Qwen/Qwen2.5-0.5B-Instruct")
app = FastAPI(title="NEXORA AI Backend")
app.add_middleware(
    CORSMiddleware, allow_origins=["*"], allow_credentials=False,
    allow_methods=["GET", "POST"], allow_headers=["*"]
)

tokenizer = None
model = None

@app.on_event("startup")
def load_model():
    global tokenizer, model
    tokenizer = AutoTokenizer.from_pretrained(MODEL_ID)
    model = AutoModelForCausalLM.from_pretrained(
        MODEL_ID, torch_dtype=torch.float32, low_cpu_mem_usage=True
    )
    model.eval()

class ChatRequest(BaseModel):
    message: str
    mode: str = "محادثة"

@app.get("/")
def health():
    return {"name": "NEXORA AI", "status": "ready" if model is not None else "loading"}

@app.post("/chat")
def chat(req: ChatRequest):
    if model is None or tokenizer is None:
        raise HTTPException(status_code=503, detail="Model is loading")
    if not req.message.strip():
        raise HTTPException(status_code=400, detail="Message is empty")
    system = (
        "أنت NEXORA AI، مساعد ذكي مفيد ودقيق. أجب بلغة المستخدم وبأسلوب واضح. "
        "إذا كان الوضع برمجة، ركز على كتابة كود صحيح واشرحه باختصار."
    )
    if req.mode == "برمجة":
        system += " أنت الآن في وضع البرمجة. أخرج الأكواد داخل كتل Markdown واذكر الملفات بوضوح."
    messages = [
        {"role": "system", "content": system},
        {"role": "user", "content": req.message[:6000]},
    ]
    prompt = tokenizer.apply_chat_template(messages, tokenize=False, add_generation_prompt=True)
    inputs = tokenizer(prompt, return_tensors="pt")
    with torch.inference_mode():
        output = model.generate(
            **inputs, max_new_tokens=600, do_sample=True,
            temperature=0.7, top_p=0.9, repetition_penalty=1.08,
            pad_token_id=tokenizer.eos_token_id
        )
    answer = tokenizer.decode(output[0][inputs["input_ids"].shape[1]:], skip_special_tokens=True).strip()
    return {"reply": answer or "مش قادر أجهز إجابة دلوقتي. جرّب صياغة السؤال بطريقة تانية."}
