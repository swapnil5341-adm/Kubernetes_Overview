const express = require("express");

const app = express();

const port = process.env.PORT || 3000;
const environment = process.env.APP_ENV || "development";

app.get("/", (req, res) => {
  res.json({
    message: "Node.js application running on Kubernetes",
    environment: environment
  });
});

app.get("/health", (req, res) => {
  res.status(200).json({
    status: "healthy"
  });
});

app.listen(port, "0.0.0.0", () => {
  console.log(`Application listening on port ${port}`);
});