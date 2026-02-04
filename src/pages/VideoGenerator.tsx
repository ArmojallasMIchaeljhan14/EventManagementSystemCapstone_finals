import React, { useState, useRef, useEffect } from "react";
import Sidebar from "@/components/Sidebar";
import { useNavigate } from "react-router-dom";
import {
  generateEventVideo,
  checkVideoStatus,
  uploadLocalImage,
  uploadRemoteImage,
  FALLBACK_VIDEO
} from "../services/klingAPI";

import { Button } from "@/components/ui/button";
import { Input } from "@/components/ui/input";
import { Textarea } from "@/components/ui/textarea";
import {
  ArrowLeft,
  Sparkles,
  Video,
  Loader2,
  Upload,
  Download,
  CheckCircle2,
  AlertCircle
} from "lucide-react";

const VideoGenerator = () => {
  // --- SIDEBAR STATE ---
  const [sidebarCollapsed, setSidebarCollapsed] = useState(false);
  
  const navigate = useNavigate();
  const fileInputRef = useRef<HTMLInputElement>(null);
  const isPolling = useRef(false);

  const [loading, setLoading] = useState(false);
  const [uploading, setUploading] = useState(false);
  const [status, setStatus] = useState({ message: "", type: "info" });
  const [progress, setProgress] = useState(0);

  const [previewImage, setPreviewImage] = useState("");
  const [videoUrl, setVideoUrl] = useState("");
  const [finalImageUrl, setFinalImageUrl] = useState<string | null>(null);

  const [category, setCategory] = useState("Wedding");
  const [details, setDetails] = useState("");

  useEffect(() => {
    // Cleanup polling on unmount
    return () => { isPolling.current = false; };
  }, []);

  const updateStatus = (msg: string, type: "info" | "success" | "error" = "info") => {
    setStatus({ message: msg, type });
  };

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setUploading(true);
    updateStatus("Uploading to cloud...");
    setPreviewImage(URL.createObjectURL(file));
    try {
      const url = await uploadLocalImage(file);
      setFinalImageUrl(url);
      updateStatus("Image ready!", "success");
    } catch (err) {
      updateStatus("Upload failed.", "error");
    } finally { setUploading(false); }
  };

  const handleImageUrlPaste = async (url: string) => {
    if (!url.startsWith("http")) return;
    setUploading(true);
    updateStatus("Validating URL...");
    try {
      const validated = await uploadRemoteImage(url);
      setFinalImageUrl(validated);
      setPreviewImage(validated);
      updateStatus("URL Validated!", "success");
    } catch (err) {
      updateStatus("URL not accessible.", "error");
    } finally { setUploading(false); }
  };

  const handleGenerate = async () => {
    if (!details.trim() || !finalImageUrl) {
      updateStatus("Missing details or image.", "error");
      return;
    }

    setLoading(true);
    setProgress(10);
    setVideoUrl("");
    updateStatus("Starting AI Task...");
    isPolling.current = true;

    try {
      const taskId = await generateEventVideo(finalImageUrl, category, details);
      console.log("Task Started Successfully. ID:", taskId);
      
      const poll = async () => {
        if (!isPolling.current) return;

        const startTime = Date.now();
        const TIMEOUT = 5 * 60 * 1000; 

        try {
          const res = await checkVideoStatus(taskId);
          const taskState = res?.data?.task_status?.toLowerCase() || "unknown";
          const video = res?.data?.video_url;

          console.log(`[Status]: ${taskState} | Progress: ${progress}%`);

          if ((taskState === "succeeded" || taskState === "completed") && video) {
            setVideoUrl(video);
            setProgress(100);
            updateStatus("Generation complete!", "success");
            setLoading(false);
            isPolling.current = false;
          } 
          else if (["failed", "cancelled", "rejected", "error"].includes(taskState)) {
            const errorMsg = res?.data?.last_error || taskState;
            handleFallback(`Task Stopped: ${errorMsg}`);
          } 
          else if (Date.now() - startTime > TIMEOUT) {
            handleFallback("Request timed out. Please check your Kling dashboard.");
          }
          else {
            setProgress(prev => {
              if (prev < 90) return prev + 2;
              if (prev < 98) return prev + 0.2; 
              return prev; 
            });
            setTimeout(poll, 5000);
          }
        } catch (err) {
          console.error("Network error during polling, retrying...", err);
          setTimeout(poll, 5000); 
        }
      };  

      poll();
    } catch (err: any) {
      console.error("Generation Start Failed:", err.message);
      handleFallback(err.message || "Could not start generation.");
    }
  };

  const handleFallback = (msg: string) => {
    isPolling.current = false;
    setVideoUrl(FALLBACK_VIDEO);
    updateStatus(msg, "error");
    setLoading(false);
    setProgress(100);
  };

  return (
    // --- LAYOUT WRAPPER ---
    <div className="flex h-screen w-screen bg-white overflow-hidden">
      
      {/* Sidebar Integration */}
      <Sidebar 
        collapsed={sidebarCollapsed} 
        onToggle={() => setSidebarCollapsed(!sidebarCollapsed)} 
      />

      {/* Main Content Area */}
      <main className="flex-1 flex flex-col h-screen w-full p-0 m-0 overflow-hidden">
        
        {/* Header - Unified Gradient Style */}
        <header className="bg-gradient-to-r from-purple-600 to-indigo-600 px-6 py-4 flex items-center justify-between shadow-md">
          <div className="flex items-center gap-4">
            <Button 
              variant="ghost" 
              onClick={() => navigate(-1)} 
              className="text-white hover:bg-white/20 gap-2"
            >
              <ArrowLeft className="h-4 w-4" /> Back
            </Button>
            <div>
              <h1 className="text-2xl font-bold text-white flex items-center gap-2">
                <Sparkles className="h-6 w-6 fill-white" /> AI Event Studio
              </h1>
              <p className="text-purple-100 text-xs">Generate cinematic AI videos from your events</p>
            </div>
          </div>
        </header>

        {/* Scrollable Content Body */}
        <section className="flex-1 overflow-auto bg-slate-50 p-6">
          <div className="max-w-6xl mx-auto">
            <div className="grid lg:grid-cols-2 gap-8 items-start">
              
              {/* Left Panel: Input */}
              <div className="space-y-6 bg-white p-6 rounded-2xl shadow-sm border border-slate-200">
                <div className="space-y-2">
                  <label className="text-sm font-semibold text-slate-700">Event Category</label>
                  <select 
                    className="w-full border border-slate-200 rounded-md p-2 bg-slate-50 outline-none focus:ring-2 focus:ring-purple-500 transition-all"
                    onChange={e => setCategory(e.target.value)}
                    value={category}
                  >
                    <option>Wedding</option>
                    <option>Sports Fest</option>
                    <option>Foundation Day</option>
                    <option>Grand Party</option>
                  </select>
                </div>

                <div className="space-y-2">
                  <label className="text-sm font-semibold text-slate-700">Scene Description</label>
                  <Textarea
                    placeholder="Describe the mood and action (e.g., 'Cinematic slow motion of the bride walking down the aisle, sunlight filtering through windows')..."
                    className="min-h-[120px] focus:ring-purple-500"
                    value={details}
                    onChange={e => setDetails(e.target.value)}
                  />
                </div>

                <div className="space-y-3">
                  <label className="text-sm font-semibold text-slate-700">Reference Image</label>
                  <div
                    onClick={() => fileInputRef.current?.click()}
                    className={`border-2 border-dashed rounded-xl p-8 text-center cursor-pointer transition-all ${
                      finalImageUrl ? 'border-green-400 bg-green-50' : 'border-slate-300 hover:border-purple-400 hover:bg-purple-50'
                    }`}
                  >
                    {uploading ? (
                      <Loader2 className="mx-auto animate-spin text-purple-500" />
                    ) : (
                      <Upload className={`mx-auto mb-2 ${finalImageUrl ? 'text-green-500' : 'text-slate-400'}`} />
                    )}
                    <p className="text-sm font-medium">
                      {finalImageUrl ? "Image Ready" : "Click to upload Base Image"}
                    </p>
                    <input type="file" hidden ref={fileInputRef} accept="image/*" onChange={handleFileChange} />
                  </div>
                  <Input 
                    placeholder="Or paste image URL" 
                    className="bg-slate-50 border-slate-200"
                    onChange={e => handleImageUrlPaste(e.target.value)} 
                  />
                </div>

                <Button 
                  onClick={handleGenerate} 
                  disabled={loading || uploading} 
                  className="w-full h-12 text-lg bg-purple-600 hover:bg-purple-700 shadow-lg shadow-purple-200 transition-all active:scale-[0.98]"
                >
                  {loading ? <Loader2 className="mr-2 animate-spin" /> : <Video className="mr-2 h-5 w-5" />}
                  {loading ? "Generating..." : "Start AI Rendering"}
                </Button>

                {status.message && (
                  <div className={`p-4 rounded-lg text-sm flex items-center gap-3 animate-in fade-in slide-in-from-top-2 ${
                    status.type === 'error' ? 'bg-red-50 text-red-700 border border-red-100' : 
                    status.type === 'success' ? 'bg-green-50 text-green-700 border border-green-100' : 
                    'bg-blue-50 text-blue-700 border border-blue-100'
                  }`}>
                    {status.type === 'error' ? <AlertCircle size={18}/> : <CheckCircle2 size={18}/>}
                    {status.message}
                  </div>
                )}

                {loading && (
                  <div className="space-y-3 p-4 bg-slate-50 rounded-xl border border-slate-100">
                    <div className="flex justify-between text-xs font-bold text-slate-600 uppercase tracking-wider">
                      <span>AI Rendering Progress</span>
                      <span>{Math.round(progress)}%</span>
                    </div>
                    <div className="h-3 bg-slate-200 rounded-full overflow-hidden shadow-inner">
                      <div 
                        className="h-full bg-gradient-to-r from-purple-500 to-indigo-500 transition-all duration-500 ease-out" 
                        style={{ width: `${progress}%` }} 
                      />
                    </div>
                  </div>
                )}
              </div>

              {/* Right Panel: Preview */}
              <div className="sticky top-0">
                <div className="aspect-video bg-slate-900 rounded-2xl overflow-hidden shadow-2xl flex items-center justify-center relative border-[6px] border-white ring-1 ring-slate-200">
                  {videoUrl ? (
                    <video key={videoUrl} controls autoPlay className="w-full h-full object-cover">
                      <source src={videoUrl} type="video/mp4" />
                    </video>
                  ) : previewImage ? (
                    <div className="relative w-full h-full">
                      <img src={previewImage} className="w-full h-full object-cover opacity-60 grayscale-[20%]" alt="Preview" />
                      <div className="absolute inset-0 flex items-center justify-center">
                         <div className="text-white text-center bg-black/40 px-4 py-2 rounded-full backdrop-blur-sm border border-white/20">
                            Waiting for Generation
                         </div>
                      </div>
                    </div>
                  ) : (
                    <div className="text-center space-y-3">
                      <div className="w-16 h-16 bg-slate-800 rounded-full flex items-center justify-center mx-auto shadow-inner">
                        <Video className="text-slate-500" size={32} />
                      </div>
                      <p className="text-slate-400 text-sm font-medium italic">Cinematic preview will appear here</p>
                    </div>
                  )}
                  
                  {loading && !videoUrl && (
                    <div className="absolute inset-0 bg-black/40 backdrop-blur-[3px] flex items-center justify-center transition-all">
                      <div className="bg-white p-6 rounded-2xl shadow-2xl flex flex-col items-center gap-4 border border-slate-100">
                        <Loader2 className="animate-spin text-purple-600 w-10 h-10" />
                        <div className="text-center">
                          <span className="font-bold text-slate-800 block">AI is creating your video</span>
                          <span className="text-xs text-slate-500">This usually takes 1-3 minutes</span>
                        </div>
                      </div>
                    </div>
                  )}
                </div>
                
                <div className="mt-6 p-4 bg-purple-50 rounded-xl border border-purple-100">
                   <h3 className="text-sm font-bold text-purple-800 flex items-center gap-2 mb-1">
                      <Sparkles className="w-4 h-4" /> Pro Tip
                   </h3>
                   <p className="text-xs text-purple-700 leading-relaxed">
                      Kling AI works best when you describe lighting (e.g., "Golden hour") and motion (e.g., "Camera pans right").
                   </p>
                </div>
              </div>

            </div>
          </div>
        </section>
      </main>
    </div>
  );
};

export default VideoGenerator;