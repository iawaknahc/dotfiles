declare global {
  const VM: typeof import("@violentmonkey/dom") &
    typeof import("@violentmonkey/ui") & {
      shortcut: typeof import("@violentmonkey/shortcut");
    };
}
export {};
