package br.com.hortifruti.escala;
import android.content.*;
public class BootReceiver extends BroadcastReceiver{
    public void onReceive(Context c,Intent i){Alarms.scheduleAll(c);}
}
