{
  convex = {
    command = "npx";
    args = [
      "--no-install"
      "convex"
      "mcp"
      "start"
    ];
  };
  vercel.url = "https://mcp.vercel.com";
}
