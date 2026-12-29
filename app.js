
const express = require('express');
const fs = require('fs');
const path = require('path');

const app = express();

app.get('/run', (req, res) => {
    const directory = path.join(__dirname, 'public');

    fs.readdir(directory, (err, files) => {
        if (err) {
            return res.status(500).send('Error reading directory');
        }

        res.json(files);
    });
});

app.listen(3000, () => {
    console.log('Server running on port 3000');
});
