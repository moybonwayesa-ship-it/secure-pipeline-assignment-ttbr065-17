const express = require('express');
const app = express();
app.get('/eval', (req, res) => {
  eval(req.query.code);
});
