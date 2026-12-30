package br.com.hortifruti.escala;
import android.app.*;
import android.content.*;
import android.graphics.*;
import android.graphics.drawable.*;
import android.hardware.biometrics.*;
import android.os.*;
import android.text.InputType;
import android.view.*;
import android.widget.*;
import java.security.MessageDigest;
import java.time.*;
import java.time.format.DateTimeFormatter;
import java.util.*;

public class MainActivity extends Activity{
    LinearLayout content, bar;
    String tab="hoje"; YearMonth month=YearMonth.now();
    static final DateTimeFormatter DF=DateTimeFormatter.ofPattern("EEE dd/MM/yyyy",new Locale("pt","BR"));
    static final DateTimeFormatter DF2=DateTimeFormatter.ofPattern("EEEE, dd 'de' MMMM",new Locale("pt","BR"));
    static final int GREEN=Color.rgb(22,101,52), GREEN2=Color.rgb(34,197,94);
    static final int ORANGE=Color.rgb(194,65,12), ORANGE2=Color.rgb(249,115,22);
    static final int DARK=Color.rgb(17,24,39), MUTED=Color.rgb(75,85,99);
    static final int BG=Color.rgb(243,244,246), CARD=Color.WHITE, BLUE=Color.rgb(29,78,216);

    int dp(int v){return Math.round(v*getResources().getDisplayMetrics().density);}
    GradientDrawable round(int color,int radius){
        GradientDrawable g=new GradientDrawable();g.setColor(color);g.setCornerRadius(dp(radius));return g;
    }
    GradientDrawable grad(int c1,int c2,int radius){
        GradientDrawable g=new GradientDrawable(GradientDrawable.Orientation.TL_BR,new int[]{c1,c2});
        g.setCornerRadius(dp(radius));return g;
    }
    LinearLayout card(){
        LinearLayout c=new LinearLayout(this);c.setOrientation(LinearLayout.VERTICAL);
        c.setBackground(round(CARD,18));c.setPadding(dp(18),dp(16),dp(18),dp(16));
        c.setElevation(dp(2));
        LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-1,-2);
        lp.setMargins(0,0,0,dp(14));c.setLayoutParams(lp);return c;
    }
    TextView tv(String s,int size,boolean bold,int color){
        TextView t=new TextView(this);t.setText(s);t.setTextSize(size);t.setTextColor(color);
        if(bold)t.setTypeface(Typeface.DEFAULT_BOLD);t.setLineSpacing(0,1.15f);return t;
    }
    TextView tv(String s,int size,boolean bold){return tv(s,size,bold,DARK);}
    Button big(String s,int bg,int fg){
        Button b=new Button(this);b.setText(s);b.setTextSize(17);b.setAllCaps(false);
        b.setTypeface(Typeface.DEFAULT_BOLD);b.setTextColor(fg);
        b.setBackground(round(bg,16));b.setMinHeight(dp(58));b.setElevation(dp(2));
        LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(-1,-2);
        lp.setMargins(0,dp(4),0,dp(4));b.setLayoutParams(lp);return b;
    }
    Button big(String s){return big(s,Color.rgb(229,231,235),DARK);}
    void add(View v){content.addView(v);}
    void section(String s){TextView t=tv(s,19,true);t.setPadding(dp(2),dp(6),0,dp(8));add(t);}

    protected void onCreate(Bundle b){
        super.onCreate(b);
        if(Build.VERSION.SDK_INT>=33) requestPermissions(new String[]{"android.permission.POST_NOTIFICATIONS"},1);
        LinearLayout root=new LinearLayout(this);root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(BG);
        LinearLayout header=new LinearLayout(this);header.setOrientation(LinearLayout.VERTICAL);
        header.setBackground(grad(GREEN,Color.rgb(21,128,61),0));
        header.setPadding(dp(20),dp(22),dp(20),dp(18));
        header.addView(tv("📅 DiaSim",23,true,Color.WHITE));
        header.addView(tv("Dia sim, dia não: trabalho e folga sem complicação",14,false,Color.rgb(220,252,231)));
        root.addView(header);
        ScrollView sv=new ScrollView(this);sv.setFillViewport(true);
        content=new LinearLayout(this);content.setOrientation(LinearLayout.VERTICAL);
        content.setPadding(dp(16),dp(16),dp(16),dp(20));
        sv.addView(content);root.addView(sv,new LinearLayout.LayoutParams(-1,0,1));
        bar=new LinearLayout(this);bar.setBackgroundColor(Color.WHITE);bar.setElevation(dp(8));
        bar.setPadding(dp(8),dp(6),dp(8),dp(6));
        root.addView(bar);setContentView(root);
        Alarms.scheduleAll(this);render();
    }
    void renderBar(){
        bar.removeAllViews();
        String[][] tabs={{"hoje","🏠  Hoje"},{"cal","📅  Calendário"},{"ajustes","⚙️  Ajustes"}};
        for(String[] t:tabs){
            boolean sel=tab.equals(t[0]);
            Button btn=big(t[1],sel?GREEN:Color.WHITE,sel?Color.WHITE:MUTED);
            btn.setTextSize(15);btn.setMinHeight(dp(52));btn.setElevation(0);
            final String k=t[0];
            btn.setOnClickListener(v->{tab=k;render();});
            LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(0,-2,1);
            lp.setMargins(dp(4),0,dp(4),0);btn.setLayoutParams(lp);
            bar.addView(btn);
        }
    }
    void render(){
        Db.sync(this);
        renderBar();content.removeAllViews();
        if(!Store.configured(this)){setup();return;}
        if(tab.equals("hoje"))renderHoje();else if(tab.equals("cal"))renderCal();else renderAjustes();
    }
    void setup(){
        LinearLayout c=card();
        c.addView(tv("Para começar 👋",22,true));
        c.addView(tv("Hoje é dia de trabalho ou de folga? A partir daí o aplicativo alterna sozinho.",16,false,MUTED));
        add(c);
        Button w=big("💼  HOJE É TRABALHO",GREEN,Color.WHITE);w.setOnClickListener(v->setRef(true));add(w);
        Button f=big("🏖️  HOJE É FOLGA",ORANGE2,Color.WHITE);f.setOnClickListener(v->setRef(false));add(f);
    }
    void setRef(boolean work){
        Store.p(this).edit().putBoolean("configured",true).putLong("refDay",LocalDate.now().toEpochDay()).putBoolean("refWork",work).apply();
        Alarms.scheduleAll(this);render();
    }
    String label(LocalDate d){return Store.isWork(this,d)?"TRABALHO":"FOLGA";}
    LocalDate next(boolean work){
        LocalDate d=LocalDate.now().plusDays(1);
        while(Store.isWork(this,d)!=work)d=d.plusDays(1);
        return d;
    }
    String cap(String s){return s.isEmpty()?s:Character.toUpperCase(s.charAt(0))+s.substring(1);}
    void renderHoje(){
        LocalDate today=LocalDate.now();boolean work=Store.isWork(this,today);
        LinearLayout hero=new LinearLayout(this);hero.setOrientation(LinearLayout.VERTICAL);
        hero.setBackground(grad(work?GREEN:ORANGE,work?GREEN2:ORANGE2,22));
        hero.setPadding(dp(20),dp(20),dp(20),dp(20));hero.setElevation(dp(4));
        LinearLayout.LayoutParams hlp=new LinearLayout.LayoutParams(-1,-2);
        hlp.setMargins(0,0,0,dp(14));hero.setLayoutParams(hlp);
        hero.addView(tv(cap(today.format(DF2)),16,false,Color.rgb(255,255,255)));
        hero.addView(tv(work?"💼  TRABALHO":"🏖️  FOLGA",36,true,Color.WHITE));
        String hol=Store.holiday(today);
        if(hol!=null)hero.addView(tv("★ Feriado: "+hol,16,true,Color.WHITE));
        String[] mk=Store.marks(this).get(today.toString());
        if(mk!=null)hero.addView(tv("Marcação: "+mk[0]+(mk[1].isEmpty()?"":" — "+mk[1]),15,false,Color.WHITE));
        add(hero);

        LinearLayout row=new LinearLayout(this);
        row.addView(miniCard("🏖️ Próxima folga",next(false),ORANGE),new LinearLayout.LayoutParams(0,-2,1));
        View sp=new View(this);row.addView(sp,new LinearLayout.LayoutParams(dp(12),1));
        row.addView(miniCard("💼 Próximo trabalho",next(true),GREEN),new LinearLayout.LayoutParams(0,-2,1));
        LinearLayout.LayoutParams rlp=new LinearLayout.LayoutParams(-1,-2);
        rlp.setMargins(0,0,0,dp(6));row.setLayoutParams(rlp);add(row);

        section("⏰ Bater ponto");
        LinearLayout pc=card();
        Map<String,String[]> pts=Store.points(this);String[] tp=pts.get(today.toString());
        pc.addView(tv(tp==null?"Hoje: nenhum ponto registrado":
            "Hoje: entrada "+(tp[0].isEmpty()?"—":tp[0])+(tp[1].isEmpty()?"":"  ·  saída "+tp[1]),16,false,MUTED));
        Button be=big("▶  BATER ENTRADA",GREEN,Color.WHITE);be.setOnClickListener(v->confirmPoint(true));pc.addView(be);
        Button bs=big("⏹  BATER SAÍDA",ORANGE2,Color.WHITE);bs.setOnClickListener(v->confirmPoint(false));pc.addView(bs);
        pc.addView(tv("Registro pessoal, guardado só neste celular.",13,false,MUTED));
        add(pc);

        section("📅 Próximos 7 dias");
        add(tv("Toque num dia para marcar troca, extra, falta ou acordo.",14,false,MUTED));
        for(int i=0;i<7;i++){final LocalDate d=today.plusDays(i);boolean w=Store.isWork(this,d);
            String h=Store.holiday(d);String[] m=Store.marks(this).get(d.toString());
            Button b=big((i==0?"Hoje · ":"")+cap(d.format(DF))+"  —  "+label(d)
                +(h!=null?"  ★":"")+(m!=null?"  ["+m[0]+"]":""),w?Color.rgb(220,252,231):Color.rgb(255,237,213),w?GREEN:ORANGE);
            b.setGravity(Gravity.CENTER_VERTICAL);b.setTextSize(15);
            b.setOnClickListener(v->markDialog(d));add(b);
        }
        section("🕘 Histórico de pontos");
        LinearLayout hc=card();
        List<String> keys=new ArrayList<>(pts.keySet());Collections.reverse(keys);
        if(keys.isEmpty())hc.addView(tv("Nenhum ponto ainda.",15,false,MUTED));
        int shown=0;
        for(String k:keys){if(shown++>=14)break;String[] v=pts.get(k);
            hc.addView(tv(k+"  ·  entrada "+(v[0].isEmpty()?"—":v[0])+(v[1].isEmpty()?"":"  ·  saída "+v[1]),15,false));}
        add(hc);
    }
    LinearLayout miniCard(String title,LocalDate d,int color){
        LinearLayout c=card();c.setPadding(dp(14),dp(14),dp(14),dp(14));
        c.addView(tv(title,14,true,color));
        c.addView(tv(cap(d.format(DateTimeFormatter.ofPattern("EEE dd/MM",new Locale("pt","BR")))),20,true));
        long days=ChronoUnitDays(LocalDate.now(),d);
        c.addView(tv(days==1?"amanhã":"em "+days+" dias",13,false,MUTED));
        return c;
    }
    long ChronoUnitDays(LocalDate a,LocalDate b){return b.toEpochDay()-a.toEpochDay();}
    void renderCal(){
        LinearLayout nav=new LinearLayout(this);nav.setGravity(Gravity.CENTER_VERTICAL);
        Button prev=big("◀",Color.WHITE,GREEN);prev.setMinHeight(dp(52));
        prev.setOnClickListener(v->{month=month.minusMonths(1);render();});
        Button nxt=big("▶",Color.WHITE,GREEN);nxt.setMinHeight(dp(52));
        nxt.setOnClickListener(v->{month=month.plusMonths(1);render();});
        TextView mt=tv(cap(month.format(DateTimeFormatter.ofPattern("MMMM yyyy",new Locale("pt","BR")))),20,true);
        mt.setGravity(Gravity.CENTER);
        nav.addView(prev,new LinearLayout.LayoutParams(0,-2,1));
        nav.addView(mt,new LinearLayout.LayoutParams(0,-2,3));
        nav.addView(nxt,new LinearLayout.LayoutParams(0,-2,1));
        add(nav);

        LinearLayout cc=card();
        String[] dow={"D","S","T","Q","Q","S","S"};
        TableLayout table=new TableLayout(this);table.setStretchAllColumns(true);
        TableRow hr=new TableRow(this);
        for(String s:dow){TextView t=tv(s,14,true,MUTED);t.setGravity(Gravity.CENTER);hr.addView(t);}
        table.addView(hr);
        LocalDate first=month.atDay(1);int start=first.getDayOfWeek().getValue()%7;int days=month.lengthOfMonth();
        int cell=0;TableRow row=new TableRow(this);
        for(int i=0;i<start;i++){row.addView(tv("",14,false));cell++;}
        Map<String,String[]> marks=Store.marks(this);
        int cWork=0,cFolga=0,cTroca=0,cExtra=0,cFalta=0,cAcordo=0,cHol=0;
        for(int day=1;day<=days;day++){
            final LocalDate d=month.atDay(day);boolean work=Store.isWork(this,d);
            if(work)cWork++;else cFolga++;
            String hol=Store.holiday(d);if(hol!=null)cHol++;
            String[] mk=marks.get(d.toString());String letter="";
            if(mk!=null){letter=mk[0].substring(0,1);
                if(mk[0].equals("TROCA"))cTroca++;if(mk[0].equals("EXTRA"))cExtra++;
                if(mk[0].equals("FALTA"))cFalta++;if(mk[0].equals("ACORDO"))cAcordo++;}
            Button b=new Button(this);
            b.setText(day+(hol!=null?"★":"")+(letter.isEmpty()?"":"\n"+letter));
            b.setTextSize(14);b.setMinHeight(dp(52));b.setMinWidth(0);
            b.setTypeface(Typeface.DEFAULT_BOLD);
            boolean isToday=d.equals(LocalDate.now());
            b.setTextColor(Color.WHITE);
            b.setBackground(round(isToday?BLUE:(work?GREEN:ORANGE2),12));
            b.setOnClickListener(v->markDialog(d));
            TableRow.LayoutParams lp=new TableRow.LayoutParams(0,-2,1);
            lp.setMargins(dp(2),dp(2),dp(2),dp(2));b.setLayoutParams(lp);
            row.addView(b);cell++;
            if(cell%7==0){table.addView(row);row=new TableRow(this);}
        }
        if(cell%7!=0)table.addView(row);
        cc.addView(table);
        cc.addView(tv("🟢 Trabalho   🟠 Folga   🔵 Hoje   ★ Feriado\nT/E/F/A = troca / extra / falta / acordo",13,false,MUTED));
        add(cc);

        section("📊 Resumo do mês");
        LinearLayout rc=card();
        rc.addView(tv("💼 Trabalho: "+cWork+" dias      🏖️ Folga: "+cFolga+" dias",16,true));
        rc.addView(tv("★ Feriados: "+cHol+"   ·   Trocas: "+cTroca+"   ·   Extras: "+cExtra,15,false));
        rc.addView(tv("Faltas: "+cFalta+"   ·   Acordos: "+cAcordo,15,false));
        add(rc);

        section("★ Feriados do mês");
        LinearLayout fc=card();boolean any=false;
        for(int day=1;day<=days;day++){LocalDate d=month.atDay(day);String h=Store.holiday(d);
            if(h!=null){any=true;fc.addView(tv(cap(d.format(DF))+" — "+h+" ("+label(d).toLowerCase()+")",15,false));}}
        if(!any)fc.addView(tv("Nenhum feriado nacional neste mês.",15,false,MUTED));
        add(fc);
    }
    void markDialog(LocalDate d){
        String hol=Store.holiday(d);String[] mk=Store.marks(this).get(d.toString());
        EditText obs=new EditText(this);obs.setHint("Observação (opcional)");if(mk!=null)obs.setText(mk[1]);
        String[] opts={"Troca","Extra","Falta","Acordo","Remover marcação"};
        new AlertDialog.Builder(this)
            .setTitle(cap(d.format(DF))+" — "+label(d)+(hol!=null?"\n★ "+hol:""))
            .setView(obs)
            .setItems(opts,(dlg,w)->{
                Map<String,String[]> m=Store.marks(this);
                if(w==4)m.remove(d.toString());
                else m.put(d.toString(),new String[]{opts[w].toUpperCase(),obs.getText().toString()});
                Store.saveMarks(this,m);Alarms.scheduleAll(this);render();
            }).setNegativeButton("Cancelar",null).show();
    }
    void renderAjustes(){
        SharedPreferences p=Store.p(this);
        section("⚙️ Ajustes da escala");
        LinearLayout c1=card();
        Button inv=big("🔁  Inverter a escala inteira",GREEN,Color.WHITE);
        inv.setOnClickListener(v->{p.edit().putBoolean("refWork",!p.getBoolean("refWork",true)).apply();Alarms.scheduleAll(this);render();});
        c1.addView(inv);
        Button todayW=big("💼  Hoje é trabalho",Color.rgb(220,252,231),GREEN);
        todayW.setOnClickListener(v->setRef(true));c1.addView(todayW);
        Button todayF=big("🏖️  Hoje é folga",Color.rgb(255,237,213),ORANGE);
        todayF.setOnClickListener(v->setRef(false));c1.addView(todayF);
        add(c1);

        section("🔔 Notificação de ponto");
        LinearLayout c2=card();
        CheckBox cb=new CheckBox(this);cb.setText("Lembrar de bater o ponto nos dias de trabalho");
        cb.setTextSize(16);cb.setTextColor(DARK);cb.setChecked(p.getBoolean("notif",true));
        cb.setOnCheckedChangeListener((v,checked)->{p.edit().putBoolean("notif",checked).apply();Alarms.scheduleAll(this);});
        c2.addView(cb);
        Button be=big(String.format("▶  Entrada às %02d:%02d",p.getInt("entryH",7),p.getInt("entryM",0)),Color.rgb(220,252,231),GREEN);
        be.setOnClickListener(v->new TimePickerDialog(this,(tp,h,m)->{p.edit().putInt("entryH",h).putInt("entryM",m).apply();Alarms.scheduleAll(this);render();},p.getInt("entryH",7),p.getInt("entryM",0),true).show());
        c2.addView(be);
        Button bs=big(String.format("⏹  Saída às %02d:%02d",p.getInt("exitH",19),p.getInt("exitM",0)),Color.rgb(255,237,213),ORANGE);
        bs.setOnClickListener(v->new TimePickerDialog(this,(tp,h,m)->{p.edit().putInt("exitH",h).putInt("exitM",m).apply();Alarms.scheduleAll(this);render();},p.getInt("exitH",19),p.getInt("exitM",0),true).show());
        c2.addView(bs);
        add(c2);

        section("🔐 Segurança do ponto");
        LinearLayout c3=card();
        Button pin=big(p.getString("pinHash","").isEmpty()?"🔑  Criar PIN do ponto":"🔑  Trocar PIN do ponto",BLUE,Color.WHITE);
        pin.setOnClickListener(v->pinDialog(true,null));c3.addView(pin);
        c3.addView(tv("A confirmação usa a digital do aparelho; se não houver digital cadastrada, usa o PIN. O ponto é um registro pessoal guardado só neste celular, sem sincronização e sem ligação com sistema de empresa.",14,false,MUTED));
        add(c3);
        add(tv("DiaSim · Versão 1.2",13,false,MUTED));
    }
    String hash(String s){try{MessageDigest md=MessageDigest.getInstance("SHA-256");byte[] h=md.digest(s.getBytes("UTF-8"));
        StringBuilder b=new StringBuilder();for(byte x:h)b.append(String.format("%02x",x));return b.toString();}catch(Exception e){return s;}}
    void pinDialog(boolean create,Runnable after){
        EditText et=new EditText(this);et.setInputType(InputType.TYPE_CLASS_NUMBER|InputType.TYPE_NUMBER_VARIATION_PASSWORD);
        et.setHint(create?"Novo PIN (4 a 6 números)":"Digite seu PIN");
        new AlertDialog.Builder(this).setTitle(create?"PIN do ponto":"Confirmar com PIN").setView(et)
            .setPositiveButton("OK",(d,w)->{
                String pin=et.getText().toString();
                if(create){if(pin.length()>=4){Store.p(this).edit().putString("pinHash",hash(pin)).apply();toast("PIN salvo");}else toast("PIN precisa de pelo menos 4 números");}
                else if(hash(pin).equals(Store.p(this).getString("pinHash",""))){if(after!=null)after.run();}
                else toast("PIN incorreto");
            }).setNegativeButton("Cancelar",null).show();
    }
    void toast(String s){Toast.makeText(this,s,Toast.LENGTH_LONG).show();}
    void confirmPoint(boolean entry){
        Runnable doIt=()->registerPoint(entry);
        if(Build.VERSION.SDK_INT>=28){
            try{
                BiometricManager bm=(BiometricManager)getSystemService(BIOMETRIC_SERVICE);
                int can=bm.canAuthenticate();
                if(can==BiometricManager.BIOMETRIC_SUCCESS){
                    BiometricPrompt bp=new BiometricPrompt.Builder(this)
                        .setTitle(entry?"Bater entrada":"Bater saída")
                        .setSubtitle("Confirme com sua digital")
                        .setNegativeButton("Usar PIN",getMainExecutor(),(d,w)->pinOrCreate(doIt))
                        .build();
                    bp.authenticate(new CancellationSignal(),getMainExecutor(),new BiometricPrompt.AuthenticationCallback(){
                        public void onAuthenticationSucceeded(BiometricPrompt.AuthenticationResult r){doIt.run();}
                        public void onAuthenticationError(int e,CharSequence s){if(e!=10)toast("Digital não confirmada: "+s);}
                    });
                    return;
                }
            }catch(Exception ignored){}
        }
        pinOrCreate(doIt);
    }
    void pinOrCreate(Runnable after){
        if(Store.p(this).getString("pinHash","").isEmpty()){
            new AlertDialog.Builder(this).setTitle("Sem digital cadastrada")
                .setMessage("Este aparelho não tem digital disponível para o app. Crie um PIN para confirmar o ponto.")
                .setPositiveButton("Criar PIN",(d,w)->pinDialog(true,null)).setNegativeButton("Cancelar",null).show();
        }else pinDialog(false,after);
    }
    void registerPoint(boolean entry){
        Map<String,String[]> pts=Store.points(this);String today=LocalDate.now().toString();
        String now=LocalTime.now().format(DateTimeFormatter.ofPattern("HH:mm"));
        String[] cur=pts.get(today);
        if(entry){if(cur==null)pts.put(today,new String[]{now,""});else cur[0]=now;}
        else{if(cur==null)pts.put(today,new String[]{"",now});else cur[1]=now;}
        Store.savePoints(this,pts);toast((entry?"Entrada":"Saída")+" registrada às "+now);render();
    }
}
