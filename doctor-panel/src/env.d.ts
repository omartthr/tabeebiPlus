/// <reference types="vite/client" />

// The map script is loaded at runtime in MapPicker.vue. Keep only the surface
// used by that component so the panel can type-check without bundling Maps.
declare namespace google {
  namespace maps {
    class Map {
      constructor(element: HTMLElement, options: Record<string, unknown>)
      addListener(event: string, callback: (event: { latLng: { lat(): number; lng(): number } }) => void): void
    }
    class Marker {
      constructor(options: Record<string, unknown>)
      setMap(map: Map | null): void
    }
    class Geocoder {
      geocode(
        request: Record<string, unknown>,
        callback: (results: { formatted_address: string }[] | null, status: string) => void,
      ): void
    }
    const Animation: { DROP: number }
  }
}

interface Window {
  google: typeof google
  initGoogleMap?: () => void
}
