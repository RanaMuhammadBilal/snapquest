import { serve } from "https://deno.land/std@0.168.0/http/server.ts"
import { createClient } from "https://esm.sh/@supabase/supabase-js@2"
import { JWT } from "npm:google-auth-library@9"

serve(async (req) => {
  try {
    const payload = await req.json()
    // Payload from Supabase Webhook contains `record` and `table`
    
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
    const supabase = createClient(supabaseUrl, supabaseKey)

    let receiverId = null;
    let title = 'SnapQuest';
    let body = 'You have a new notification!';

    if (payload.table === 'post_likes') {
      const { post_id, user_id: liker_id } = payload.record;
      // Get the post owner
      const { data: post } = await supabase.from('posts').select('user_id').eq('id', post_id).single();
      if (!post) throw new Error("Post not found");
      if (post.user_id === liker_id) return new Response("Liked own post, ignoring", { status: 200 }); // Ignore self-likes
      
      receiverId = post.user_id;

      const { data: liker } = await supabase.from('profiles').select('name').eq('id', liker_id).single();
      body = `${liker?.name || 'Someone'} liked your photo! ❤️`;

    } else if (payload.table === 'follows') {
      const { follower_id, following_id } = payload.record;
      receiverId = following_id;
      
      const { data: follower } = await supabase.from('profiles').select('name').eq('id', follower_id).single();
      body = `${follower?.name || 'Someone'} started following you! 👤`;
    } else {
      return new Response("Unknown table trigger", { status: 400 });
    }

    // Get receiver's FCM token
    const { data: receiverProfile } = await supabase.from('profiles').select('fcm_token').eq('id', receiverId).single();
    const fcmToken = receiverProfile?.fcm_token;

    if (!fcmToken) {
      return new Response("Receiver has no FCM token. Aborting.", { status: 200 });
    }

    // Authenticate with Firebase
    const serviceAccountStr = Deno.env.get('FIREBASE_SERVICE_ACCOUNT');
    if (!serviceAccountStr) throw new Error("Missing FIREBASE_SERVICE_ACCOUNT in Edge Function secrets.");
    const serviceAccount = JSON.parse(serviceAccountStr);

    const jwtClient = new JWT({
      email: serviceAccount.client_email,
      key: serviceAccount.private_key,
      scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
    });
    
    const tokens = await jwtClient.authorize();
    const accessToken = tokens.access_token;

    // Send the notification via Firebase HTTP v1 API
    const fcmUrl = `https://fcm.googleapis.com/v1/projects/${serviceAccount.project_id}/messages:send`;
    
    const fcmResponse = await fetch(fcmUrl, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${accessToken}`
      },
      body: JSON.stringify({
        message: {
          token: fcmToken,
          notification: { title, body },
          data: {
             click_action: "FLUTTER_NOTIFICATION_CLICK"
          }
        }
      })
    });

    const fcmData = await fcmResponse.json();
    return new Response(JSON.stringify({ success: true, fcmData }), { headers: { "Content-Type": "application/json" } })

  } catch (err) {
    console.error("Function error:", err);
    return new Response(String(err?.message ?? err), { status: 500 })
  }
})
