package br.com.hortifruti.escala;
import android.app.*;
import android.content.*;
import android.os.Build;
import java.time.LocalDate;
public class AlarmReceiver extends BroadcastReceiver{
    public void onReceive(Context c,Intent i){
        Alarms.scheduleAll(c);
        if(!Store.configured(c))return;
        if(!Store.isWork(c,LocalDate.now()))return;
        String msg=i.getStringExtra("msg");int code=i.getIntExtra("code",1);
        NotificationManager nm=(NotificationManager)c.getSystemService(Context.NOTIFICATION_SERVICE);
        if(Build.VERSION.SDK_INT>=26){
            NotificationChannel ch=new NotificationChannel("ponto","Lembrete de ponto",NotificationManager.IMPORTANCE_HIGH);
            nm.createNotificationChannel(ch);
        }
        Intent open=new Intent(c,MainActivity.class);
        PendingIntent pi=PendingIntent.getActivity(c,code,open,PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
        Notification.Builder b=Build.VERSION.SDK_INT>=26?new Notification.Builder(c,"ponto"):new Notification.Builder(c);
        b.setSmallIcon(android.R.drawable.ic_dialog_info).setContentTitle("Escala Dia Sim Dia Não")
         .setContentText(msg).setContentIntent(pi).setAutoCancel(true);
        nm.notify(code,b.build());
    }
}
