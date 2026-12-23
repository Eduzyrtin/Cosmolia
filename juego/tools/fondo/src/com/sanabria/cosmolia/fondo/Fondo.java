package com.sanabria.cosmolia.fondo;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.res.AssetManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.LinearGradient;
import android.graphics.Matrix;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.RadialGradient;
import android.graphics.Shader;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.os.SystemClock;
import android.service.wallpaper.WallpaperService;
import android.view.SurfaceHolder;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileReader;
import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.Random;

/**
 * El fondo de pantalla: el mundo pintado, y la nave que llega y se posa. Cada
 * rato, al volver a mirar el móvil, despega y sale hacia otro de los mundos que
 * se han pisado en el juego.
 *
 * Para no gastar batería no usa el motor del juego: pone unas láminas ya
 * pintadas (tools/fondos.gd) y solo mueve la nave. Se mueve unos segundos al
 * mirarlo; después no dibuja nada, y con la pantalla apagada o una aplicación
 * delante, tampoco. En ahorro de batería se queda quieto.
 */
public class Fondo extends WallpaperService {
    static final long CAMBIA = 20 * 60 * 1000;  // ms entre un mundo y otro
    static final float LLEGA = 13f;             // s que tarda en posarse
    static final float SALE = 5f;               // y en irse
    static final float FUNDE = 1.2f;
    static final float MIRA = 5f;               // s de cielo vivo al volver a mirar
    static final int PASO = 33;                 // ms entre fotogramas con la nave en marcha
    static final int PASO_CIELO = 80;           // y cuando solo hay estrellas

    @Override
    public Engine onCreateEngine() {
        return new Motor();
    }

    class Motor extends Engine {
        private final Handler reloj = new Handler(Looper.getMainLooper());
        private final Runnable pinta = this::pintar;
        private final Paint lapiz = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG);
        private final Paint luz = new Paint(Paint.ANTI_ALIAS_FLAG);
        private final Matrix m = new Matrix();
        private final Path llama = new Path();
        private final Random azar = new Random();
        private final float[] estrellas = new float[5 * 26];  // x, y, tamaño, fase, prisa
        private final float[] fugaz = new float[5];           // x, y, vx, vy, cuándo
        private Bitmap lamina, nave;
        private int ancho, alto;
        private int mundo = -1;
        private int que_nave = -1;
        private float suelo = 0.70f;     // a qué altura de la lámina se posa la nave
        private long desde;              // cuándo empezó lo que está haciendo
        private long cambio;             // y cuándo se cambió de mundo
        private int hace = QUIETO;
        private boolean visible, ahorra;
        private float pagina = 0.5f;
        private BroadcastReceiver ahorro;

        static final int QUIETO = 0, LLEGANDO = 1, SALIENDO = 2;

        @Override
        public void onCreate(SurfaceHolder s) {
            super.onCreate(s);
            for (int i = 0; i < estrellas.length; i += 5) {
                estrellas[i] = azar.nextFloat();
                estrellas[i + 1] = azar.nextFloat() * 0.55f;
                estrellas[i + 2] = 0.6f + azar.nextFloat();
                estrellas[i + 3] = azar.nextFloat() * 6.28f;
                estrellas[i + 4] = 0.8f + azar.nextFloat() * 1.8f;
            }
            ahorro = new BroadcastReceiver() {
                @Override
                public void onReceive(Context c, Intent i) {
                    mirarAhorro();
                    if (visible) pintar();
                }
            };
            IntentFilter f = new IntentFilter(PowerManager.ACTION_POWER_SAVE_MODE_CHANGED);
            if (Build.VERSION.SDK_INT >= 33) registerReceiver(ahorro, f, Context.RECEIVER_NOT_EXPORTED);
            else registerReceiver(ahorro, f);
            mirarAhorro();
        }

        @Override
        public void onDestroy() {
            super.onDestroy();
            visible = false;
            reloj.removeCallbacks(pinta);
            unregisterReceiver(ahorro);
        }

        private void mirarAhorro() {
            PowerManager p = (PowerManager) getSystemService(POWER_SERVICE);
            ahorra = p != null && p.isPowerSaveMode();
        }

        @Override
        public void onSurfaceChanged(SurfaceHolder s, int f, int w, int h) {
            super.onSurfaceChanged(s, f, w, h);
            ancho = w;
            alto = h;
            if (lamina == null) poner(mundos().get(0));
            pintar();
        }

        @Override
        public void onSurfaceDestroyed(SurfaceHolder s) {
            super.onSurfaceDestroyed(s);
            visible = false;
            reloj.removeCallbacks(pinta);
        }

        @Override
        public void onOffsetsChanged(float x, float y, float px, float py, int ix, int iy) {
            if (px <= 0f || px > 1f || pagina == x) return;
            pagina = x;
            if (visible) pintar();
        }

        @Override
        public void onVisibilityChanged(boolean si) {
            visible = si;
            reloj.removeCallbacks(pinta);
            if (!si) {
                if (hace != QUIETO) {   // la próxima vez, ya posada
                    if (hace == SALIENDO) poner(siguiente());
                    hace = QUIETO;
                }
                return;
            }
            long ahora = SystemClock.elapsedRealtime();
            List<Integer> hay = mundos();
            if (!hay.contains(mundo)) poner(hay.get(0));
            if (cambio == 0) hacer(LLEGANDO);
            else if (ahora - cambio > CAMBIA && !ahorra) hacer(hay.size() > 1 ? SALIENDO : LLEGANDO);
            else hacer(QUIETO);
            if (hace != QUIETO) cambio = ahora;
            fugaz[0] = 0.15f + 0.6f * azar.nextFloat();
            fugaz[1] = 0.05f + 0.25f * azar.nextFloat();
            fugaz[2] = (azar.nextBoolean() ? 1f : -1f) * (0.35f + 0.3f * azar.nextFloat());
            fugaz[3] = 0.10f + 0.15f * azar.nextFloat();
            fugaz[4] = 0.8f + 2.5f * azar.nextFloat();
            pintar();
        }

        private void hacer(int cosa) {
            hace = cosa;
            desde = SystemClock.elapsedRealtime();
        }

        /** Los mundos pisados y la nave puesta los deja escritos el juego (fondo.gd). */
        private List<Integer> mundos() {
            List<Integer> lista = new ArrayList<>();
            int suya = 0;
            try (BufferedReader r = new BufferedReader(new FileReader(new File(getFilesDir(), "fondo.txt")))) {
                String l;
                while ((l = r.readLine()) != null) {
                    if (l.startsWith("nave=")) suya = Integer.parseInt(l.substring(5).trim());
                    if (l.startsWith("mundos="))
                        for (String x : l.substring(7).split(",")) if (!x.trim().isEmpty()) lista.add(Integer.parseInt(x.trim()));
                }
            } catch (IOException | NumberFormatException e) {
                // aún no se ha jugado: la Luna y la nave de siempre
            }
            if (lista.isEmpty()) lista.add(0);
            if (suya != que_nave) {
                Bitmap b = leer("fondo/nave_" + suya + ".png", 1);
                if (b != null) nave = b;
                que_nave = suya;
            }
            return lista;
        }

        private int siguiente() {
            List<Integer> l = mundos();
            return l.get((l.indexOf(mundo) + 1) % l.size());
        }

        private void poner(int cual) {
            Bitmap b = leer("fondo/mundo_" + cual + ".jpg", Math.max(ancho, alto) <= 1300 ? 2 : 1);
            if (b == null && cual != 0) b = leer("fondo/mundo_0.jpg", 1);
            if (b != null) lamina = b;
            mundo = cual;
        }

        private Bitmap leer(String ruta, int menos) {
            AssetManager a = getAssets();
            try (InputStream i = a.open(ruta)) {
                BitmapFactory.Options o = new BitmapFactory.Options();
                o.inSampleSize = menos;
                return BitmapFactory.decodeStream(i, null, o);
            } catch (IOException e) {
                return null;
            }
        }

        private void pintar() {
            reloj.removeCallbacks(pinta);
            SurfaceHolder s = getSurfaceHolder();
            if (ancho == 0 || lamina == null || !s.getSurface().isValid()) return;
            float t = (SystemClock.elapsedRealtime() - desde) / 1000f;
            if (hace == SALIENDO && t > SALE) {
                poner(siguiente());
                hacer(LLEGANDO);
                t = 0f;
            } else if (hace == LLEGANDO && t > LLEGA) {
                hacer(QUIETO);
                t = 0f;
            }
            Canvas c = null;
            try {
                c = Build.VERSION.SDK_INT >= 26 ? s.lockHardwareCanvas() : s.lockCanvas();
                if (c != null) dibujar(c, t);
            } finally {
                if (c != null) s.unlockCanvasAndPost(c);
            }
            if (!visible || ahorra) return;
            if (hace != QUIETO) reloj.postDelayed(pinta, PASO);
            else if (t < MIRA) reloj.postDelayed(pinta, PASO_CIELO);
            // y si no, nada: se queda la última imagen
        }

        private void dibujar(Canvas c, float t) {
            float k = Math.max((float) ancho / lamina.getWidth(), (float) alto / lamina.getHeight());
            if (ancho < alto) k *= 1.06f;  // sitio para moverse al cambiar de página
            float sobra = ancho - lamina.getWidth() * k;
            float x0 = sobra * (0.35f + 0.30f * pagina);
            // que el suelo se vea siempre, también con la pantalla tumbada
            float y0 = Math.max(alto - lamina.getHeight() * k, Math.min(0f, alto * suelo - lamina.getHeight() * k * suelo));
            m.setScale(k, k);
            m.postTranslate(x0, y0);
            lapiz.setAlpha(255);
            c.drawBitmap(lamina, m, lapiz);
            float w = lamina.getWidth() * k, h = lamina.getHeight() * k;
            float vivo = hace != QUIETO ? 1f : Math.max(0f, 1f - t / MIRA);
            if (!ahorra && vivo > 0f) cielo(c, t, vivo, w, h, x0, y0);
            float px = x0 + w * 0.5f, pie = y0 + h * suelo;
            float lado = Math.min(ancho, alto) * 0.17f;
            float sube = 0f, empuja = 0f;
            if (hace == LLEGANDO && !ahorra) {
                float q = Math.min(t / (LLEGA - 1f), 1f);
                sube = (pie + lado) * (1f - q) * (1f - q);
                empuja = q < 1f ? 0.55f + 0.45f * q : 0f;
                px += Math.sin(q * 3.1416f) * (1f - q) * ancho * 0.22f;
            } else if (hace == SALIENDO) {
                float q = Math.max(0f, t - 0.4f) / (SALE - 0.4f);
                sube = (pie + lado) * q * q * 1.15f;
                empuja = 1f;
            }
            if (nave != null) naveEn(c, px, pie - sube, lado, empuja, t);
            float negro = hace == SALIENDO ? (t - SALE + FUNDE) / FUNDE : (hace == LLEGANDO ? 1f - t / FUNDE : 0f);
            if (negro > 0f && !ahorra) c.drawColor(Color.argb((int) (255 * Math.min(negro, 1f)), 6, 3, 1));
        }

        private void cielo(Canvas c, float t, float vivo, float w, float h, float x0, float y0) {
            for (int i = 0; i < estrellas.length; i += 5) {
                float b = (float) Math.sin(t * estrellas[i + 4] + estrellas[i + 3]);
                if (b <= 0f) continue;
                luz.setShader(null);
                luz.setColor(Color.argb((int) (190 * b * b * vivo), 255, 240, 210));
                c.drawCircle(x0 + w * estrellas[i], y0 + h * estrellas[i + 1], w * 0.0016f * estrellas[i + 2], luz);
            }
            float f = t - fugaz[4];
            if (f > 0f && f < 0.8f) {
                float x = x0 + w * (fugaz[0] + fugaz[2] * f), y = y0 + h * (fugaz[1] + fugaz[3] * f);
                float cx = x - w * fugaz[2] * 0.28f, cy = y - h * fugaz[3] * 0.28f;
                luz.setShader(new LinearGradient(x, y, cx, cy, Color.argb((int) (230 * Math.sin(f / 0.8f * 3.1416f)), 255, 246, 224), 0x00ffbe63, Shader.TileMode.CLAMP));
                luz.setStrokeWidth(w * 0.0035f);
                c.drawLine(x, y, cx, cy, luz);
                luz.setShader(null);
            }
        }

        private void naveEn(Canvas c, float x, float pie, float lado, float empuja, float t) {
            float medio = lado * nave.getWidth() / nave.getHeight() * 0.5f;
            if (empuja > 0f) {
                float largo = lado * (0.55f + 0.35f * empuja) * (1f + 0.10f * (float) Math.sin(t * 47f) + 0.06f * (float) Math.sin(t * 83f));
                float y = pie - lado * 0.08f;
                luz.setShader(new RadialGradient(x, y + largo * 0.3f, lado * 0.9f, 0x66ffb450, 0x00ffb450, Shader.TileMode.CLAMP));
                c.drawCircle(x, y + largo * 0.3f, lado * 0.9f, luz);
                for (int i = 0; i < 2; i++) {
                    float a = lado * (i == 0 ? 0.13f : 0.07f), l = largo * (i == 0 ? 1f : 0.6f);
                    llama.reset();
                    llama.moveTo(x - a, y);
                    llama.quadTo(x - a * 1.1f, y + l * 0.45f, x, y + l);
                    llama.quadTo(x + a * 1.1f, y + l * 0.45f, x + a, y);
                    llama.close();
                    luz.setShader(new LinearGradient(x, y, x, y + l, i == 0 ? 0xffffb03a : 0xfffff4d8, 0x00ff7a1e, Shader.TileMode.CLAMP));
                    c.drawPath(llama, luz);
                }
                luz.setShader(null);
            }
            m.setScale(lado / nave.getHeight(), lado / nave.getHeight());
            m.postTranslate(x - medio, pie - lado);
            c.drawBitmap(nave, m, lapiz);
        }
    }
}
