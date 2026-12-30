package br.com.hortifruti.escala;
import android.content.*;
import java.time.*;
import java.util.*;
public class Store {
    public static SharedPreferences p(Context c){return c.getSharedPreferences("escala",Context.MODE_PRIVATE);}
    public static boolean configured(Context c){return p(c).getBoolean("configured",false);}
    public static boolean isWorkBase(Context c,LocalDate d){
        long ref=p(c).getLong("refDay",LocalDate.now().toEpochDay());
        boolean refWork=p(c).getBoolean("refWork",true);
        long diff=Math.abs(d.toEpochDay()-ref);
        return diff%2==0?refWork:!refWork;
    }
    public static Map<String,String[]> marks(Context c){
        Map<String,String[]> m=new HashMap<>();
        String s=p(c).getString("marks","");
        if(s.isEmpty())return m;
        for(String e:s.split("\n")){String[] a=e.split("\\|",3);if(a.length>=2)m.put(a[0],new String[]{a[1],a.length>2?a[2]:""});}
        return m;
    }
    public static void saveMarks(Context c,Map<String,String[]> m){
        StringBuilder b=new StringBuilder();
        for(Map.Entry<String,String[]> e:m.entrySet())b.append(e.getKey()).append("|").append(e.getValue()[0]).append("|").append(e.getValue()[1].replace("\n"," ")).append("\n");
        p(c).edit().putString("marks",b.toString()).apply();
    }
    public static boolean isWork(Context c,LocalDate d){
        boolean w=isWorkBase(c,d);
        String[] mk=marks(c).get(d.toString());
        if(mk!=null&&mk[0].equals("TROCA"))w=!w;
        if(mk!=null&&mk[0].equals("EXTRA"))w=true;
        return w;
    }
    public static Map<String,String[]> points(Context c){
        Map<String,String[]> m=new TreeMap<>();
        String s=p(c).getString("points","");
        if(s.isEmpty())return m;
        for(String e:s.split("\n")){String[] a=e.split("\\|",3);if(a.length>=2)m.put(a[0],new String[]{a[1],a.length>2?a[2]:""});}
        return m;
    }
    public static void savePoints(Context c,Map<String,String[]> m){
        StringBuilder b=new StringBuilder();
        for(Map.Entry<String,String[]> e:m.entrySet())b.append(e.getKey()).append("|").append(e.getValue()[0]).append("|").append(e.getValue()[1]).append("\n");
        p(c).edit().putString("points",b.toString()).apply();
    }
    public static String holiday(LocalDate d){
        int y=d.getYear();int mo=d.getMonthValue();int da=d.getDayOfMonth();
        String key=mo+"-"+da;
        Map<String,String> f=new HashMap<>();
        f.put("1-1","Confraternização Universal");f.put("4-21","Tiradentes");f.put("5-1","Dia do Trabalho");
        f.put("9-7","Independência do Brasil");f.put("10-12","Nossa Senhora Aparecida");f.put("11-2","Finados");
        f.put("11-15","Proclamação da República");f.put("11-20","Consciência Negra");f.put("12-25","Natal");
        if(f.containsKey(key))return f.get(key);
        LocalDate easter=easter(y);
        if(d.equals(easter.minusDays(48)))return "Carnaval (segunda-feira)";
        if(d.equals(easter.minusDays(47)))return "Carnaval (terça-feira)";
        if(d.equals(easter.minusDays(2)))return "Sexta-feira Santa";
        if(d.equals(easter))return "Páscoa";
        if(d.equals(easter.plusDays(60)))return "Corpus Christi";
        return null;
    }
    static LocalDate easter(int y){
        int a=y%19,b=y/100,c=y%100,d=b/4,e=b%4,f=(b+8)/25,g=(b-f+1)/3;
        int h=(19*a+b-d-g+15)%30,i=c/4,k=c%4,l=(32+2*e+2*i-h-k)%7;
        int m=(a+11*h+22*l)/451,mo=(h+l-7*m+114)/31,da=((h+l-7*m+114)%31)+1;
        return LocalDate.of(y,mo,da);
    }
}
