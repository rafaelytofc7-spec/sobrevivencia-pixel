package br.com.hortifruti.escala;
import android.app.*;
import android.content.*;
import android.os.Build;
import java.time.*;
public class Alarms {
    public static void scheduleAll(Context c){
        SharedPreferences p=Store.p(c);
        if(!p.getBoolean("notif",true))return;
        schedule(c,1,p.getInt("entryH",7),p.getInt("entryM",0),"Hora de bater o ponto de entrada");
        schedule(c,2,p.getInt("exitH",19),p.getInt("exitM",0),"Hora de bater o ponto de saída");
    }
    static void schedule(Context c,int code,int h,int m,String msg){
        LocalDateTime t=LocalDate.now().atTime(h,m);
        if(!t.isAfter(LocalDateTime.now()))t=t.plusDays(1);
        Intent i=new Intent(c,AlarmReceiver.class);i.putExtra("msg",msg);i.putExtra("code",code);
        PendingIntent pi=PendingIntent.getBroadcast(c,code,i,PendingIntent.FLAG_UPDATE_CURRENT|PendingIntent.FLAG_IMMUTABLE);
        AlarmManager am=(AlarmManager)c.getSystemService(Context.ALARM_SERVICE);
        long when=t.atZone(ZoneId.systemDefault()).toInstant().toEpochMilli();
        try{
            if(Build.VERSION.SDK_INT>=31&&!am.canScheduleExactAlarms())am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,when,pi);
            else am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,when,pi);
        }catch(Exception e){am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,when,pi);}
    }
}
