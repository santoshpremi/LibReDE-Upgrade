package tools.descartes.librede;

import tools.descartes.librede.algorithm.SimpleApproximation;
import tools.descartes.librede.configuration.Service;
import tools.descartes.librede.exceptions.EstimationException;
import tools.descartes.librede.exceptions.InitializationException;
import tools.descartes.librede.linalg.Vector;
import tools.descartes.librede.metrics.Aggregation;
import tools.descartes.librede.models.EstimationProblem;
import tools.descartes.librede.models.observation.OutputFunction;
import tools.descartes.librede.models.observation.VectorObservationModel;
import tools.descartes.librede.models.observation.equations.ConstantValue;
import tools.descartes.librede.models.observation.equations.ServiceDemandLawEquation;
import tools.descartes.librede.models.state.IStateModel;
import tools.descartes.librede.models.state.constraints.Unconstrained;
import tools.descartes.librede.repository.IRepositoryCursor;
import tools.descartes.librede.testutils.ObservationDataGenerator;
import tools.descartes.librede.units.Time;
import tools.descartes.librede.units.UnitsFactory;

import static tools.descartes.librede.linalg.LinAlg.vector;

public class MinimalWorkingExample {

    public static void main(String[] args) {
        System.out.println("LibReDE Minimal Working Example");
        System.out.println("=================================");

        Librede.init();

        Vector demands = vector(0.25, 0.1, 0.3, 0.4, 0.0);
        ObservationDataGenerator generator = new ObservationDataGenerator(42, 5, 1);
        generator.setDemands(demands);

        IRepositoryCursor cursor = generator.getRepository().getCursor(
                UnitsFactory.eINSTANCE.createQuantity(0.0, Time.SECONDS),
                UnitsFactory.eINSTANCE.createQuantity(1.0, Time.SECONDS));

        IStateModel<Unconstrained> stateModel = generator.getStateModel();
        VectorObservationModel model = new VectorObservationModel();
        for (Service service : generator.getStateModel().getAllServices()) {
            ServiceDemandLawEquation sdl = new ServiceDemandLawEquation(
                    stateModel, cursor, stateModel.getResources().get(0), service);
            model.addOutputFunction(new OutputFunction(sdl, new ConstantValue(stateModel, 1.0)));
        }

        SimpleApproximation algorithm = new SimpleApproximation(Aggregation.AVERAGE);
        try {
            algorithm.initialize(new EstimationProblem(stateModel, model), cursor, 60);

            System.out.println("\nRunning estimation...");
            for (int i = 0; i < 10; i++) {
                generator.nextObservation();
                cursor.next();
                algorithm.update();
                Vector estimates = algorithm.estimate();

                System.out.println("Iteration " + (i + 1) + ":");
                for (int j = 0; j < estimates.rows(); j++) {
                    System.out.println("  Service " + j + " demand: " + estimates.get(j) + "s");
                }
            }

            System.out.println("\nBaseline established successfully!");
            algorithm.destroy();
        } catch (InitializationException | EstimationException e) {
            System.err.println("Error: " + e.getMessage());
            e.printStackTrace();
        }
    }
}




