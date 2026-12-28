import { createApp } from "vue";
import App from "./App.vue";
import { trackPageviews } from "./composables/useReading";
import { router } from "./router";
import "./styles/main.css";

trackPageviews(router);

createApp(App).use(router).mount("#app");
