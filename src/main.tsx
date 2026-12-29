import React from 'react';
import ReactDOM from 'react-dom/client';
import { App } from './App';
import { validateContent } from './content';
import './ui/theme/theme.css';

if (import.meta.env.DEV) {
  const errors = validateContent();
  if (errors.length > 0) {
    console.error('[HINEL] konten tidak valid:', errors);
  }
}

ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
);
