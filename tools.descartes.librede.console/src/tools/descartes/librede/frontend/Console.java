/**
 * ==============================================
 *  LibReDE : Library for Resource Demand Estimation
 * ==============================================
 *
 * (c) Copyright 2013-2018, by Simon Spinner, Johannes Grohmann
 *  and Contributors.
 *
 * Project Info:   http://www.descartes-research.net/
 *
 * All rights reserved. This software is made available under the terms of the
 * Eclipse Public License (EPL) v1.0 as published by the Eclipse Foundation
 * http://www.eclipse.org/legal/epl-v10.html
 *
 * This software is distributed in the hope that it will be useful, but
 * WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY
 * or FITNESS FOR A PARTICULAR PURPOSE. See the Eclipse Public License (EPL)
 * for more details.
 *
 * You should have received a copy of the Eclipse Public License (EPL)
 * along with this software; if not visit http://www.eclipse.org or write to
 * Eclipse Foundation, Inc., 308 SW First Avenue, Suite 110, Portland, 97204 USA
 * Email: license (at) eclipse.org
 *
 * [Java is a trademark or registered trademark of Sun Microsystems, Inc.
 * in the United States and other countries.]
 */
package tools.descartes.librede.frontend;

import java.io.File;
import java.nio.file.Path;
import java.nio.file.Paths;

import org.apache.log4j.BasicConfigurator;
import org.apache.log4j.Logger;
import org.eclipse.emf.common.util.URI;
import org.eclipse.emf.ecore.resource.Resource;
import org.eclipse.emf.ecore.resource.ResourceSet;
import org.eclipse.emf.ecore.resource.impl.ResourceSetImpl;
import org.eclipse.emf.ecore.xmi.impl.XMIResourceFactoryImpl;
import org.kohsuke.args4j.CmdLineException;
import org.kohsuke.args4j.CmdLineParser;
import org.kohsuke.args4j.Option;

import tools.descartes.librede.Librede;
import tools.descartes.librede.bayesplusplus.BayesLibrary;
import tools.descartes.librede.configuration.ConfigurationPackage;
import tools.descartes.librede.configuration.LibredeConfiguration;
import tools.descartes.librede.ipopt.java.IpoptLibrary;
import tools.descartes.librede.nnls.NNLSLibrary;
import tools.descartes.librede.registry.Registry;

public class Console {

	private static final Logger log = Logger.getLogger(Console.class);

	@Option(name = "--configuration", required = true, aliases = {
			"-c" }, usage = "Path to a configuration file (*.librede)")
	private File configurationFile;

	private Path currentPath;

	public static void main(String[] args) {
		Console instance = new Console();
		instance.run(args);
	}

	public void run(String[] args) {
		BasicConfigurator.configure();

		CmdLineParser parser = new CmdLineParser(this);
		try {
			currentPath = Paths.get("").toAbsolutePath();

			parser.parseArgument(args);

			Librede.initLogging();
			Librede.init();

			// Set up JNA search paths for native libraries before initializing them
			// This is needed for standalone mode (OSGi handles this automatically)
			setupNativeLibraryPaths();

			// Initialize native libraries - these are optional and may fail on some
			// platforms
			// (e.g., ARM64 Mac if native libraries aren't available)
			try {
				IpoptLibrary.init();
			} catch (UnsatisfiedLinkError | NoClassDefFoundError e) {
				log.warn("Could not initialize IPOPT library. Approaches requiring IPOPT will be unavailable: "
						+ e.getMessage());
			} catch (Exception e) {
				log.warn("Could not initialize IPOPT library. Approaches requiring IPOPT will be unavailable.", e);
			}

			try {
				NNLSLibrary.init();
			} catch (UnsatisfiedLinkError | NoClassDefFoundError e) {
				log.warn("Could not initialize NNLS library. Approaches requiring NNLS will be unavailable: "
						+ e.getMessage());
			} catch (Exception e) {
				log.warn("Could not initialize NNLS library. Approaches requiring NNLS will be unavailable.", e);
			}

			try {
				BayesLibrary.init();
			} catch (UnsatisfiedLinkError | NoClassDefFoundError e) {
				log.warn("Could not initialize Bayes++ library. Approaches requiring Bayes++ will be unavailable: "
						+ e.getMessage());
			} catch (Exception e) {
				log.warn("Could not initialize Bayes++ library. Approaches requiring Bayes++ will be unavailable.", e);
			}

			LibredeConfiguration config = loadConfiguration(configurationFile);

			Librede.execute(config);
		} catch (CmdLineException ex) {
			System.err.println(ex.getMessage());
			parser.printUsage(System.err);
		} catch (Exception ex) {
			log.error("Error executing resource demand estimation.", ex);
		}
	}

	private LibredeConfiguration loadConfiguration(File path) {
		// Use Librede.loadConfiguration which properly resolves proxies
		return Librede.loadConfiguration(Paths.get(path.getAbsolutePath()));
	}

	/**
	 * Set up JNA search paths for native libraries in standalone mode.
	 * This mimics what OSGi BundleActivators do, but works for standalone
	 * execution.
	 * Note: We rely on the -Djna.library.path system property set by
	 * librede.sh/librede.bat
	 * rather than calling NativeLibrary.addSearchPath() to avoid initializing JNA's
	 * native library (jnidispatch) which may be the wrong architecture.
	 */
	private void setupNativeLibraryPaths() {
		// The shell script already sets -Djna.library.path, so JNA should find the
		// libraries
		// We just verify the path exists and log it for debugging
		String jnaLibraryPath = System.getProperty("jna.library.path");
		if (jnaLibraryPath != null && !jnaLibraryPath.isEmpty()) {
			File libPath = new File(jnaLibraryPath);
			if (libPath.exists() && libPath.isDirectory()) {
				log.debug("JNA library path set to: " + jnaLibraryPath);
			} else {
				log.debug("JNA library path specified but directory does not exist: " + jnaLibraryPath);
			}
		} else {
			log.debug("JNA library path not set via system property - libraries may not be found");
		}
	}
}
