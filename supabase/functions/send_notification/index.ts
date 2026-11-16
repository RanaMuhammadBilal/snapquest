import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"
import { JWT } from "npm:google-auth-library@9"

serve(async (req) => {
  try {
    const payload = await req.json()
    // We only care about the notifications table now!
    if (payload.table !== 'notifications') {
      return new Response("Not a notification, ignoring.", { status: 200 });
    }

    const { receiver_id, actor_id, type } = payload.record;
    
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseKey)

    // Get the receiver's FCM token
    const { data: receiver } = await supabase.from('profiles').select('fcm_token').eq('id', receiver_id).single();
    const fcmToken = receiver?.fcm_token;
    if (!fcmToken) return new Response("No FCM token", { status: 200 });

    // Determine the message body
    let title = 'SnapQuest';
    let body = 'You have a new notification!';

    if (type === 'like' || type === 'follow' || type === 'comment') {
      const { data: actor } = await supabase.from('profiles').select('name').eq('id', actor_id).single();
      const actorName = actor?.name || 'Someone';
      
      if (type === 'like') body = `${actorName} liked your snap! ❤️`;
      if (type === 'follow') body = `${actorName} started following you! 👤`;
      if (type === 'comment') body = `${actorName} commented on your snap! 💬`;
    } 
    else if (type === 'streak_warning_6h') body = "⚠️ Only 6 hours left to save your Snap streak!";
    else if (type === 'streak_warning_3h') body = "⏳ 3 hours left! Snap a pic to keep your streak alive.";
    else if (type === 'streak_warning_1h') body = "🚨 1 hour left! Don't lose your streak!";
    else if (type === 'streak_warning_10m') body = "🔥 10 MINUTES LEFT! Hurry up and snap!";
    else if (type === 'streak_broken') body = "🧊 Oh no! Your streak has been broken.";

    // Authenticate with Firebase & Send
    const serviceAccountStr = Deno.env.get('FIREBASE_SERVICE_ACCOUNT');
    if (!serviceAccountStr) throw new Error("Missing FIREBASE_SERVICE_ACCOUNT in Edge Function secrets.");
    const serviceAccount = JSON.parse(serviceAccountStr);
    const jwtClient = new JWT({
      email: serviceAccount.client_email,
      key: serviceAccount.private_key,
      scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
    });
    
    const tokens = await jwtClient.authorize();
    
    const fcmUrl = `https://fcm.googleapis.com/v1/projects/${serviceAccount.project_id}/messages:send`;
    const fcmResponse = await fetch(fcmUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${tokens.access_token}`
      },
      body: JSON.stringify({
        message: {
          token: fcmToken,
          notification: { title, body },
          data: { click_action: "FLUTTER_NOTIFICATION_CLICK" }
        }
      })
    });

    return new Response(JSON.stringify(await fcmResponse.json()), { headers: { "Content-Type": "application/json" } })
  } catch (err) {
    return new Response(String(err), { status: 500 })
  }
})
