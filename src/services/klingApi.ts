export const FALLBACK_VIDEO = "https://cdn.pixabay.com/video/2023/10/24/186357-877714578_tiny.mp4";
const CLOUDINARY_URL = "https://api.cloudinary.com/v1_1/dgc1w405n/image/upload";
const CLOUDINARY_PRESET = "videoaigenerator";

const uploadToCloudinary = async (fileOrUrl: File | string): Promise<string> => {
  const fd = new FormData();
  fd.append("file", fileOrUrl);
  fd.append("upload_preset", CLOUDINARY_PRESET);
  const res = await fetch(CLOUDINARY_URL, { method: "POST", body: fd });
  if (!res.ok) throw new Error("Cloudinary upload failed.");
  const json = await res.json();
  return `https://res.cloudinary.com/dgc1w405n/image/upload/f_jpg/${json.public_id}.jpg`;
};

export const uploadLocalImage = (file: File) => uploadToCloudinary(file);
export const uploadRemoteImage = (url: string) => uploadToCloudinary(url);

export const generateEventVideo = async (image: string, category: string, details: string) => {
  const res = await fetch("http://localhost:4000/api/kling/generate", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ image, prompt: `Cinematic ${category}: ${details}` })
  });
  const json = await res.json();
  if (!res.ok) throw new Error(json.error || "Generation rejected by API");
  return json.task_id;
};

export const checkVideoStatus = async (taskId: string) => {
  const res = await fetch(`http://localhost:4000/api/kling/status/${taskId}`);
  return res.json();
};