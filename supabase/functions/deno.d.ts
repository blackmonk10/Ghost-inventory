// Deno type declarations for TypeScript support in VS Code
declare namespace Deno {
  function serve(handler: (req: Request) => Response | Promise<Response>): void;
  namespace env {
    function get(key: string): string | undefined;
  }
  interface FetchOptions {
    method?: string;
    headers?: HeadersInit;
    body?: BodyInit;
  }
}

// Suppress module resolution errors for esm.sh imports
declare module "https://esm.sh/@supabase/supabase-js@2" {
  export * from "@supabase/supabase-js";
}

declare module "https://deno.land/std@0.208.0/*" {
  export * from "std/*";
}
