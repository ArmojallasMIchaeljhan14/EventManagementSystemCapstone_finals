import express from "express";
import cors from "cors";
import fetch from "node-fetch"; 
import dotenv from "dotenv";
import nodemailer from "nodemailer";

dotenv.config();

const app = express();
app.use(cors());
app.use(express.json());

// --- CONFIGURATION ---
const PORT = process.env.PORT || 4000;
const KLING_API_KEY = process.env.KLING_API_KEY;
const KLING_BASE_URL = "https://api-singapore.klingai.com";

// In-memory store for OTPs (Use Redis for production)
const otpStore = new Map();

// --- 1. OTP / AUTHENTICATION ---

const transporter = nodemailer.createTransport({
  service: "gmail",
  auth: {
    user: process.env.EMAIL_USER,
    pass: process.env.EMAIL_PASS,
  },
});

app.post("/api/auth/send-otp", async (req, res) => {
  const { email } = req.body;
  const otp = Math.floor(100000 + Math.random() * 900000).toString();
  otpStore.set(email, { otp, expires: Date.now() + 600000 }); // 10 min expiry

  try {
    await transporter.sendMail({
      from: `"AI Studio" <${process.env.EMAIL_USER}>`,
      to: email,
      subject: "Your Access Code",
      text: `Your OTP is: ${otp}. It expires in 10 minutes.`,
    });
    console.log(`[Auth] OTP sent to ${email}`);
    res.json({ success: true, message: "OTP sent!" });
  } catch (error) {
    console.error("[Auth Error]:", error);
    res.status(500).json({ error: "Failed to send email" });
  }
});

app.post("/api/auth/verify-otp", (req, res) => {
  const { email, otp } = req.body;
  const record = otpStore.get(email);

  if (record && record.otp === otp && Date.now() < record.expires) {
    otpStore.delete(email);
    res.json({ success: true, token: "mock-jwt-token-2026" });
  } else {
    res.status(400).json({ error: "Invalid or expired OTP" });
  }
});

// --- 2. KLING AI PROXY ---

// -------------------- GENERATE VIDEO --------------------
app.post("/api/kling/generate", async (req, res) => {
  const { image, prompt } = req.body;
  
  try {
    // 1. Validate Image URL (Kling requires a PUBLIC URL)
    if (!image.startsWith("http")) {
      return res.status(400).json({ error: "Image must be a public URL, not a local blob." });
    }

    const response = await fetch(`${KLING_BASE_URL}/v1/videos/image-to-video`, {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${KLING_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "kling-v1", 
        image: image,
        prompt: prompt,
        mode: "std", 
        duration: "5",
        config: { aspect_ratio: "16:9" }
      }),
    });

    const result = await response.json();
    
    // Check your terminal for this table! It will tell you the exact error.
    console.table([{ 
      Code: result.code, 
      Msg: result.message, 
      TaskID: result.data?.task_id || "NONE" 
    }]);

    if (result.code === 0 && result.data?.task_id) {
      res.json({ task_id: result.data.task_id });
    } else {
      // Return the specific reason (e.g., "1001: Safety filter triggered")
      res.status(400).json({ 
        error: result.message || "Kling API Error", 
        code: result.code 
      });
    }
  } catch (err) {
    res.status(500).json({ error: "Internal Server Error" });
  }
});

// -------------------- CHECK STATUS --------------------
app.get("/api/kling/status/:taskId", async (req, res) => {
  try {
    const response = await fetch(`${KLING_BASE_URL}/v1/videos/tasks/${req.params.taskId}`, {
      headers: { "Authorization": `Bearer ${KLING_API_KEY}` },
    });
    const result = await response.json();
    
    // Path updated for 2026: data -> task_result -> videos -> [0] -> url
    const task = result.data;
    const videoUrl = task?.task_result?.videos?.[0]?.url || null;
    const creditsUsed = task?.final_unit_deduction || 0;

    if (task?.task_status === "succeeded") {
        console.log(`[Kling Success] Task ${req.params.taskId} deducted ${creditsUsed} units.`);
    }

    res.json({
      data: {
        task_status: task?.task_status, // 'submitted', 'processing', 'succeeded', 'failed'
        video_url: videoUrl,
        deduction: creditsUsed
      }
    });
  } catch (err) {
    console.error("[Status Error]:", err);
    res.status(500).json({ error: "Status check failed" });
  }
});

app.listen(PORT, () => {
    console.log(`--- AI STUDIO BACKEND ---`);
    console.log(`🚀 Server: http://localhost:${PORT}`);
    console.log(`🔑 Key Loaded: ${KLING_API_KEY ? "YES" : "NO"}`);
    console.log(`--------------------------`);
});