import UIKit
import FirebaseAuth
import FirebaseFirestore

class TasksViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    
    @IBOutlet weak var tasksTableView: UITableView!
    
    var tasks: [ToDoTask] = []
    let db = Firestore.firestore()
    var userId: String? {
        return Auth.auth().currentUser?.uid
    }
    
    // Botón logout creado como propiedad para referenciarlo luego
    private var logoutButton: UIButton!
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        tasksTableView.dataSource = self
        tasksTableView.delegate = self
        
        // Botón para añadir tareas en la barra de navegación derecha
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .add,
                                                            target: self,
                                                            action: #selector(addTaskButtonTapped))
        
        // Botón para borrar tareas completadas en la barra de navegación izquierda
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Borrar Completadas",
                                                           style: .plain,
                                                           target: self,
                                                           action: #selector(deleteCompletedTasks))
        
        // Crear botón logout abajo en la vista
        setupLogoutButton()
        
        loadTasks()
    }
    
    func setupLogoutButton() {
        logoutButton = UIButton(type: .system)
        logoutButton.setTitle("Cerrar sesión", for: .normal)
        logoutButton.backgroundColor = .systemRed
        logoutButton.setTitleColor(.white, for: .normal)
        logoutButton.layer.cornerRadius = 8
        logoutButton.addTarget(self, action: #selector(logoutButtonTapped), for: .touchUpInside)
        
        view.addSubview(logoutButton)
        logoutButton.translatesAutoresizingMaskIntoConstraints = false
        
        NSLayoutConstraint.activate([
            logoutButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -20),
            logoutButton.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            logoutButton.widthAnchor.constraint(equalToConstant: 200),
            logoutButton.heightAnchor.constraint(equalToConstant: 44)
        ])
    }
    
    func loadTasks() {
        guard let userId = userId else { return }
        db.collection("Tasks")
            .whereField("userId", isEqualTo: userId)
            .getDocuments { snapshot, error in
                if let error = error {
                    print("Error loading tasks: \(error)")
                    return
                }
                self.tasks = snapshot?.documents.compactMap { doc in
                    try? doc.data(as: ToDoTask.self)
                } ?? []
                DispatchQueue.main.async {
                    self.tasksTableView.reloadData()
                }
            }
    }
    
    @objc func addTaskButtonTapped() {
        let alert = UIAlertController(title: "Nueva tarea", message: "Escribe el título de la tarea", preferredStyle: .alert)
        alert.addTextField { textField in
            textField.placeholder = "Título"
        }
        
        let addAction = UIAlertAction(title: "Añadir", style: .default) { _ in
            guard let textField = alert.textFields?.first,
                  let taskTitle = textField.text,
                  !taskTitle.isEmpty,
                  let userId = self.userId else { return }
            
            let newTask = ToDoTask(userId: userId, title: taskTitle, done: false)
            
            do {
                _ = try self.db.collection("Tasks").addDocument(from: newTask)
                self.loadTasks()
            } catch {
                print("Error saving task: \(error)")
            }
        }
        
        let cancelAction = UIAlertAction(title: "Cancelar", style: .cancel)
        
        alert.addAction(addAction)
        alert.addAction(cancelAction)
        
        present(alert, animated: true)
    }
    
    @objc func deleteCompletedTasks() {
        let completedTasks = tasks.filter { $0.done }
        let batch = db.batch()
        
        for task in completedTasks {
            if let id = task.id {
                let docRef = db.collection("Tasks").document(id)
                batch.deleteDocument(docRef)
            }
        }
        
        batch.commit { error in
            if let error = error {
                print("Error deleting completed tasks: \(error)")
                return
            }
            self.loadTasks()
        }
    }
    
    @objc func logoutButtonTapped() {
        do {
            try Auth.auth().signOut()
            print("User signed out successfully")

            if let navigationController = self.navigationController {
                if navigationController.viewControllers.first == self {
                    // Si es el root, se dismiss porque fue presentado modally
                    self.dismiss(animated: true)
                } else {
                    // Si no, haces pop para volver a login
                    navigationController.popViewController(animated: true)
                }
            } else {
                // Si no tiene navigation controller, dismiss por si acaso
                self.dismiss(animated: true)
            }
            
        } catch let signOutError as NSError {
            print("Error signing out: \(signOutError.localizedDescription)")
        }
    }


    
    // MARK: UITableViewDataSource
    
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return tasks.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "TaskCell") ??
            UITableViewCell(style: .default, reuseIdentifier: "TaskCell")
        
        let task = tasks[indexPath.row]
        cell.textLabel?.text = task.title
        cell.accessoryType = task.done ? .checkmark : .none
        
        return cell
    }
    
    // MARK: UITableViewDelegate
    
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let task = tasks[indexPath.row]
        guard let id = task.id else { return }
        
        db.collection("Tasks").document(id).updateData([
            "done": !task.done
        ]) { error in
            if let error = error {
                print("Error updating task: \(error)")
                return
            }
            self.loadTasks()
        }
    }
}
