class SupabaseConfig {
  // Replace these with your Supabase credentials from Project Settings -> API
  /// Direct Supabase Cloud URL (Cloudflare CDN)
  static const String directSupabaseUrl = 'https://qzfvfypclmrvojiblusw.supabase.co';

  /// ADB Reverse USB Proxy URL (tunnels to PC where internet / VPN is available)
  static const String usbProxyUrl = 'http://127.0.0.1:54321';

  /// Currently active URL (dynamically detected at app start)
  static String supabaseUrl = directSupabaseUrl;

  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InF6ZnZmeXBjbG1ydm9qaWJsdXN3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTE2MzIwNjAsImV4cCI6MjEwNzIwODA2MH0.8q5VgEDvC3UIyqN4GkvvBuUCkdSv2bvey024CuWwYnM';

  /// Helper to check if credentials have been configured
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty;
}
