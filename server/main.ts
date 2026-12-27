import { gatewayServer } from "./gateway.ts";

gatewayServer(process.env).listen(8080, "0.0.0.0");
