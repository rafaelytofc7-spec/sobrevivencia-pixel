package br.com.hortifruti.escala;
import android.content.*;
import android.database.sqlite.*;
import java.time.*;
import java.util.*;
// Banco SQLite do DiaSim (diasim.db), esquema em banco-de-dados/diasim.sql.
// Nesta versao ele e o espelho seguro dos dados: o SharedPreferences continua
// sendo a fonte que a tela le, e cada renderizacao sincroniza tudo para o
// banco (migracao dos dados existentes na primeira abertura, sem apagar nada).
// Assim nao ha risco de perder escala, marcacoes ou pontos na troca.
public class Db extends SQLiteOpenHelper {
    public Db(Context c){super(c,"diasim.db",null,1);}
    public void onCreate(SQLiteDatabase db){
        db.execSQL("CREATE TABLE IF NOT EXISTS configuracao (id INTEGER PRIMARY KEY CHECK (id = 1), nome_app TEXT NOT NULL DEFAULT 'DiaSim', data_referencia TEXT NOT NULL, referencia_eh_trabalho INTEGER NOT NULL DEFAULT 1 CHECK (referencia_eh_trabalho IN (0,1)), hora_entrada TEXT NOT NULL DEFAULT '07:00', hora_saida TEXT NOT NULL DEFAULT '19:00', notificar INTEGER NOT NULL DEFAULT 1 CHECK (notificar IN (0,1)), minutos_antes_notificacao INTEGER NOT NULL DEFAULT 15 CHECK (minutos_antes_notificacao >= 0), pin_hash TEXT, pin_sal TEXT, usar_digital INTEGER NOT NULL DEFAULT 1 CHECK (usar_digital IN (0,1)), atualizado_em TEXT NOT NULL DEFAULT (datetime('now','localtime')))");
        db.execSQL("CREATE TABLE IF NOT EXISTS marcacao_dia (id INTEGER PRIMARY KEY AUTOINCREMENT, data TEXT NOT NULL UNIQUE, tipo TEXT NOT NULL CHECK (tipo IN ('troca','extra','falta','acordo')), observacao TEXT, criado_em TEXT NOT NULL DEFAULT (datetime('now','localtime')), atualizado_em TEXT NOT NULL DEFAULT (datetime('now','localtime')))");
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_marcacao_data ON marcacao_dia(data)");
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_marcacao_tipo ON marcacao_dia(tipo)");
        db.execSQL("CREATE TABLE IF NOT EXISTS acordo (id INTEGER PRIMARY KEY AUTOINCREMENT, data TEXT NOT NULL, tipo TEXT NOT NULL CHECK (tipo IN ('troca','banco_horas','folga','outro')), pessoa TEXT, detalhes TEXT, cumprido INTEGER NOT NULL DEFAULT 0 CHECK (cumprido IN (0,1)), criado_em TEXT NOT NULL DEFAULT (datetime('now','localtime')))");
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_acordo_data ON acordo(data)");
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_acordo_pendente ON acordo(cumprido, data)");
        db.execSQL("CREATE TABLE IF NOT EXISTS registro_ponto (id INTEGER PRIMARY KEY AUTOINCREMENT, data TEXT NOT NULL, tipo TEXT NOT NULL CHECK (tipo IN ('entrada','saida')), horario TEXT NOT NULL, metodo TEXT NOT NULL CHECK (metodo IN ('digital','pin','sem_confirmacao')), observacao TEXT, criado_em TEXT NOT NULL DEFAULT (datetime('now','localtime')))");
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_ponto_data ON registro_ponto(data, tipo)");
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_ponto_horario ON registro_ponto(horario)");
        db.execSQL("CREATE TABLE IF NOT EXISTS feriado_personalizado (id INTEGER PRIMARY KEY AUTOINCREMENT, data TEXT NOT NULL UNIQUE, nome TEXT NOT NULL, criado_em TEXT NOT NULL DEFAULT (datetime('now','localtime')))");
        db.execSQL("CREATE INDEX IF NOT EXISTS idx_feriado_data ON feriado_personalizado(data)");
    }
    public void onUpgrade(SQLiteDatabase db,int oldV,int newV){ onCreate(db); }
    // Sincroniza preferencias -> banco. Nunca apaga as preferencias.
    public static void sync(Context c){
        try{
            SharedPreferences p=Store.p(c);
            SQLiteDatabase db=new Db(c).getWritableDatabase();
            db.beginTransaction();
            try{
                if(p.getBoolean("configured",false)){
                    ContentValues v=new ContentValues();
                    v.put("id",1); v.put("nome_app","DiaSim");
                    v.put("data_referencia",LocalDate.ofEpochDay(p.getLong("refDay",LocalDate.now().toEpochDay())).toString());
                    v.put("referencia_eh_trabalho",p.getBoolean("refWork",true)?1:0);
                    v.put("hora_entrada",String.format(Locale.US,"%02d:%02d",p.getInt("entryH",7),p.getInt("entryM",0)));
                    v.put("hora_saida",String.format(Locale.US,"%02d:%02d",p.getInt("exitH",19),p.getInt("exitM",0)));
                    v.put("notificar",p.getBoolean("notif",true)?1:0);
                    String pin=p.getString("pinHash","");
                    if(pin.isEmpty()) v.putNull("pin_hash"); else v.put("pin_hash",pin);
                    v.put("atualizado_em",LocalDateTime.now().toString().replace('T',' '));
                    db.insertWithOnConflict("configuracao",null,v,SQLiteDatabase.CONFLICT_REPLACE);
                }
                db.delete("marcacao_dia",null,null);
                for(Map.Entry<String,String[]> e:Store.marks(c).entrySet()){
                    String tipo=e.getValue()[0].toLowerCase(Locale.ROOT);
                    if(!(tipo.equals("troca")||tipo.equals("extra")||tipo.equals("falta")||tipo.equals("acordo"))) continue;
                    ContentValues v=new ContentValues();
                    v.put("data",e.getKey()); v.put("tipo",tipo); v.put("observacao",e.getValue()[1]);
                    db.insertWithOnConflict("marcacao_dia",null,v,SQLiteDatabase.CONFLICT_REPLACE);
                }
                db.delete("registro_ponto",null,null);
                for(Map.Entry<String,String[]> e:Store.points(c).entrySet()){
                    String[] t=e.getValue();
                    if(t.length>0&&t[0]!=null&&!t[0].isEmpty()) ponto(db,e.getKey(),"entrada",t[0]);
                    if(t.length>1&&t[1]!=null&&!t[1].isEmpty()) ponto(db,e.getKey(),"saida",t[1]);
                }
                db.setTransactionSuccessful();
            } finally { db.endTransaction(); db.close(); }
        }catch(Exception ignored){ /* banco nunca pode travar a tela */ }
    }
    static void ponto(SQLiteDatabase db,String data,String tipo,String hhmm){
        ContentValues v=new ContentValues();
        v.put("data",data); v.put("tipo",tipo);
        v.put("horario",data+" "+hhmm+":00"); v.put("metodo","sem_confirmacao");
        db.insert("registro_ponto",null,v);
    }
}
