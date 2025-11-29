from fastapi import FastAPI, Depends, HTTPException, status, UploadFile, File, Form
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from sqlalchemy import create_engine, Column, Integer, String, TIMESTAMP, ForeignKey, DECIMAL, Boolean
from sqlalchemy.orm import sessionmaker, declarative_base, Session
from pydantic import BaseModel
from datetime import datetime
import hashlib
import shutil
import os
import requests

# --- MI CONFIGURACIÓN ---
CARPETA_ARCHIVOS = "media_storage"
os.makedirs(CARPETA_ARCHIVOS, exist_ok=True)

# Conexión a BD (Ajusta tu puerto si es necesario, ej: 3306 o 3307)
DATABASE_URI = "mysql+mysqlconnector://root:@localhost:3307/bd_u3"

engine = create_engine(DATABASE_URI)
SessionLocal = sessionmaker(bind=engine, autocommit=False, autoflush=False)
Base = declarative_base()

# Inicializo la app
app = FastAPI(title="LogiTrack API - Backend Agentes", description="API para gestión de última milla")

# Habilito carpeta de imágenes
app.mount("/media", StaticFiles(directory=CARPETA_ARCHIVOS), name="media")

# Configuro CORS (Crucial para que Flutter Web pueda ver las imágenes y conectarse)
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# --- 1. MODELOS DE BASE DE DATOS ---

class RolDB(Base):
    __tablename__ = "roles"
    id = Column(Integer, primary_key=True)
    nombre = Column(String(50))

class UsuarioDB(Base):
    __tablename__ = "usuarios"
    id = Column(Integer, primary_key=True, index=True)
    usuario = Column(String(50), unique=True)
    password = Column(String(255))
    nombre_completo = Column(String(100))
    id_rol = Column(Integer, ForeignKey("roles.id"), default=3)
    fecha_registro = Column(TIMESTAMP, default=datetime.now)

class AsistenciaDB(Base):
    __tablename__ = "asistencias"
    id = Column(Integer, primary_key=True, index=True)
    id_usuario = Column(Integer, ForeignKey("usuarios.id"))
    latitud = Column(DECIMAL(10, 8))
    longitud = Column(DECIMAL(11, 8))
    direccion = Column(String(255))
    fecha = Column(TIMESTAMP, default=datetime.now)

class PaqueteDB(Base):
    __tablename__ = "paquetes"
    id = Column(Integer, primary_key=True, index=True)
    direccion_entrega = Column(String(255))
    descripcion = Column(String(255))
    id_repartidor = Column(Integer, ForeignKey("usuarios.id"))
    entregado = Column(Boolean, default=False)

class EntregaDB(Base):
    __tablename__ = "entregas"
    id = Column(Integer, primary_key=True, index=True)
    id_paquete = Column(Integer, ForeignKey("paquetes.id"), unique=True)
    id_repartidor = Column(Integer, ForeignKey("usuarios.id"))
    latitud = Column(DECIMAL(10, 8))
    longitud = Column(DECIMAL(11, 8))
    direccion_actual = Column(String(255))
    ruta_evidencia = Column(String(255))
    fecha_entrega = Column(TIMESTAMP, default=datetime.now)

Base.metadata.create_all(bind=engine)

# --- 2. ESQUEMAS PYDANTIC ---

class LoginRequest(BaseModel):
    usuario: str
    password: str

class RegistroRequest(BaseModel):
    usuario: str
    password: str
    nombre_completo: str

class AsistenciaReq(BaseModel):
    uid: int
    lat: float
    lon: float

class NuevoPaqueteReq(BaseModel):
    direccion_entrega: str
    descripcion: str
    id_repartidor: int

# --- 3. FUNCIONES DE AYUDA ---

def get_database():
    db = SessionLocal()
    try: yield db
    finally: db.close()

def hash_pass(texto: str):
    return hashlib.md5(texto.encode()).hexdigest()

def obtener_direccion_gps(lat, lon):
    try:
        url = f"https://nominatim.openstreetmap.org/reverse?format=json&lat={lat}&lon={lon}"
        r = requests.get(url, headers={"User-Agent": "LogiTrack/Proyect"})
        data = r.json()
        return data.get("display_name", "Ubicación desconocida")
    except:
        return "Error al consultar GPS"

# --- 4. ENDPOINTS ---

@app.post("/api/registro", tags=["Autenticación"])
def registrar_agente(datos: RegistroRequest, db: Session = Depends(get_database)):
    existe = db.query(UsuarioDB).filter(UsuarioDB.usuario == datos.usuario).first()
    if existe:
        raise HTTPException(status_code=400, detail="Ese usuario ya está ocupado")
    
    nuevo_usuario = UsuarioDB(
        usuario=datos.usuario,
        password=hash_pass(datos.password),
        nombre_completo=datos.nombre_completo,
        id_rol=3 
    )
    db.add(nuevo_usuario)
    db.commit()
    return {"status": "creado", "msg": f"Listo, agente {datos.usuario} registrado."}

@app.post("/api/auth", tags=["Autenticación"])
def login(credenciales: LoginRequest, db: Session = Depends(get_database)):
    user_db = db.query(UsuarioDB).filter(UsuarioDB.usuario == credenciales.usuario).first()
    if not user_db or user_db.password != hash_pass(credenciales.password):
        raise HTTPException(status_code=401, detail="Usuario o contraseña incorrectos")
    
    return {
        "status": "ok",
        "user_id": user_db.id,
        "nombre": user_db.nombre_completo,
        "rol": "Agente"
    }

@app.post("/api/asistencia", tags=["Operaciones"])
def registrar_asistencia(data: AsistenciaReq, db: Session = Depends(get_database)):
    direccion_txt = obtener_direccion_gps(data.lat, data.lon)
    nuevo_registro = AsistenciaDB(
        id_usuario=data.uid, 
        latitud=data.lat, 
        longitud=data.lon, 
        direccion=direccion_txt
    )
    db.add(nuevo_registro)
    db.commit()
    return {"msg": "Asistencia registrada correctamente", "ubicacion": direccion_txt}

@app.post("/api/admin/paquete", tags=["Administración"])
def asignar_paquete(datos: NuevoPaqueteReq, db: Session = Depends(get_database)):
    repartidor = db.query(UsuarioDB).filter(UsuarioDB.id == datos.id_repartidor).first()
    if not repartidor:
        raise HTTPException(status_code=404, detail="No encontré al repartidor con ese ID")

    nuevo_paquete = PaqueteDB(
        direccion_entrega=datos.direccion_entrega,
        descripcion=datos.descripcion,
        id_repartidor=datos.id_repartidor,
        entregado=False
    )
    db.add(nuevo_paquete)
    db.commit()
    db.refresh(nuevo_paquete)
    return {"status": "ok", "msg": f"Paquete asignado a {repartidor.usuario}", "id": nuevo_paquete.id}

@app.post("/api/entrega", tags=["Logística"])
async def confirmar_entrega(
    id_paquete: int = Form(...),
    id_repartidor: int = Form(...),
    lat: float = Form(...),
    lon: float = Form(...),
    foto: UploadFile = File(...),
    db: Session = Depends(get_database)
):
    paquete = db.query(PaqueteDB).filter(PaqueteDB.id == id_paquete).first()
    if not paquete:
        raise HTTPException(400, "El paquete no existe")
    if paquete.entregado:
        raise HTTPException(400, "Error: Este paquete ya figura como entregado")

    nombre_archivo = f"evidencia_{id_paquete}_{int(datetime.now().timestamp())}.jpg"
    ruta_final = os.path.join(CARPETA_ARCHIVOS, nombre_archivo)
    
    with open(ruta_final, "wb") as buffer:
        shutil.copyfileobj(foto.file, buffer)

    direccion_entrega = obtener_direccion_gps(lat, lon)
    
    nueva_entrega = EntregaDB(
        id_paquete=id_paquete, 
        id_repartidor=id_repartidor,
        latitud=lat, 
        longitud=lon,
        direccion_actual=direccion_entrega, 
        ruta_evidencia=ruta_final
    )
    
    paquete.entregado = True
    db.add(nueva_entrega)
    db.commit()
    
    return {
        "status": "Entrega Completada", 
        "ubicacion_detectada": direccion_entrega
    }

# === ESTA ES LA FUNCIÓN CORRECTA PARA OBTENER PAQUETES ===
@app.get("/api/paquetes/{user_id}", tags=["Logística"])
def mis_paquetes(user_id: int, db: Session = Depends(get_database)):
    # 1. Traigo TODOS los paquetes del usuario (entregados y no entregados)
    paquetes = db.query(PaqueteDB).filter(PaqueteDB.id_repartidor == user_id).all()
    
    resultado = []
    
    for p in paquetes:
        item = {
            "id": p.id,
            "direccion_entrega": p.direccion_entrega,
            "descripcion": p.descripcion,
            "entregado": p.entregado, 
            "lat_real": None,
            "lon_real": None,
            "foto_ruta": None
        }
        
        # 2. Si ya se entregó, buscamos la evidencia
        if p.entregado:
            entrega = db.query(EntregaDB).filter(EntregaDB.id_paquete == p.id).first()
            if entrega:
                item["lat_real"] = float(entrega.latitud) if entrega.latitud else None
                item["lon_real"] = float(entrega.longitud) if entrega.longitud else None
                
                # Corrección de rutas para Windows
                if entrega.ruta_evidencia:
                    ruta_limpia = entrega.ruta_evidencia.replace("\\", "/") 
                    item["foto_ruta"] = ruta_limpia.split("/")[-1]
        
        resultado.append(item)

    return resultado