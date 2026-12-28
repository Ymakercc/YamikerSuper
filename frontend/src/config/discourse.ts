/**
 * Address of the Discourse site itself, for pages that this frontend does not have
 * (sign up, password reset, user profiles, admin). Set VITE_DISCOURSE_URL when building
 * for production. When it is empty, links point to the site that serves this frontend.
 */
export const DISCOURSE_URL: string = (
  import.meta.env.VITE_DISCOURSE_URL ?? (import.meta.env.DEV ? "http://localhost:3000" : "")
).replace(/\/+$/, "");
